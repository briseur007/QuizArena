import argon2 from 'argon2';
import { Types } from 'mongoose';
import type { z } from 'zod';
import type { Role } from '../../middlewares/auth.js';
import { conflict, unauthorized, unprocessable } from '../../middlewares/error.js';
import { Attempt } from '../attempts/attempt.model.js';
import { finalizeExpiredAttempts } from '../attempts/grading.js';
import type { changePasswordBody, loginBody, registerBody, updateMeBody } from './auth.schemas.js';
import { type Progress, progressFor } from './level.js';
import { Session } from './session.model.js';
import {
  formatRefreshToken,
  hashSecret,
  newRefreshSecret,
  parseRefreshToken,
  refreshExpiry,
  sameHash,
  signAccessToken,
} from './tokens.js';
import { User } from './user.model.js';

// A6 : Argon2id (paramètres par défaut de la bibliothèque, recommandés par l'OWASP).
const hashPassword = (password: string) => argon2.hash(password, { type: argon2.argon2id });

// Empreinte factice : on vérifie un mot de passe même si l'e-mail est inconnu,
// pour que le temps de réponse ne révèle pas quels comptes existent.
let dummyHash: Promise<string> | undefined;
const getDummyHash = () => (dummyHash ??= hashPassword('mot-de-passe-factice'));

export interface UserDto extends Progress {
  id: string;
  name: string;
  email: string;
  role: Role;
}

interface UserLike {
  _id: Types.ObjectId;
  name: string;
  email: string;
  role: string;
}

/** Progression de l'étudiant (voir level.ts) ; l'enseignant n'en a pas. */
async function progressOf(userId: string, role: string): Promise<Progress> {
  if (role !== 'student') return progressFor(0);
  const studentId = new Types.ObjectId(userId);
  // Une tentative abandonnée (temps écoulé) compte une fois corrigée.
  await finalizeExpiredAttempts({ studentId });
  const [row] = await Attempt.aggregate<{ points: number }>([
    { $match: { studentId, status: 'submitted' } },
    { $group: { _id: '$quizId', best: { $max: '$score' } } }, // meilleure tentative par quiz
    { $group: { _id: null, points: { $sum: '$best' } } },
  ]);
  return progressFor(row?.points ?? 0);
}

export async function toUserDto(user: UserLike): Promise<UserDto> {
  const id = user._id.toString();
  return { id, name: user.name, email: user.email, role: user.role as Role, ...(await progressOf(id, user.role)) };
}

async function openSession(user: UserLike) {
  const secret = newRefreshSecret();
  const session = await Session.create({
    userId: user._id,
    tokenHash: hashSecret(secret),
    expiresAt: refreshExpiry(),
  });
  const sessionId = session._id.toString();
  return {
    user: await toUserDto(user),
    accessToken: signAccessToken(user._id.toString(), user.role as Role, sessionId),
    refreshToken: formatRefreshToken(sessionId, secret),
  };
}

export async function register(input: z.infer<typeof registerBody>) {
  if (await User.exists({ email: input.email })) {
    throw conflict('Un compte existe déjà avec cette adresse', 'EMAIL_TAKEN');
  }
  const user = await User.create({
    name: input.name,
    email: input.email,
    role: input.role,
    passwordHash: await hashPassword(input.password),
  });
  return openSession(user);
}

export async function login(input: z.infer<typeof loginBody>) {
  const user = await User.findOne({ email: input.email }).select('+passwordHash');
  const ok = await argon2.verify(user?.passwordHash ?? (await getDummyHash()), input.password);
  if (!user || !ok) throw unauthorized('E-mail ou mot de passe incorrect', 'INVALID_CREDENTIALS');
  return openSession(user);
}

/**
 * A6 : rotation. Chaque refresh remplace le secret ; l'ancien refresh token
 * devient inutilisable. Si un ancien token est rejoué (vol probable), la
 * session entière est révoquée.
 */
export async function refresh(refreshToken: string) {
  const parsed = parseRefreshToken(refreshToken);
  if (!parsed || !Types.ObjectId.isValid(parsed.sessionId)) throw unauthorized('Session invalide', 'REFRESH_INVALID');

  const session = await Session.findById(parsed.sessionId);
  if (!session || session.expiresAt < new Date()) throw unauthorized('Session expirée', 'REFRESH_INVALID');

  const presentedHash = hashSecret(parsed.secret);
  if (!sameHash(presentedHash, session.tokenHash)) {
    await session.deleteOne();
    throw unauthorized('Session révoquée', 'REFRESH_REUSED');
  }

  // Mise à jour conditionnelle : si deux refresh arrivent en même temps avec le
  // même token, un seul gagne ; l'autre reçoit 401.
  const secret = newRefreshSecret();
  const rotated = await Session.findOneAndUpdate(
    { _id: session._id, tokenHash: session.tokenHash },
    { tokenHash: hashSecret(secret), expiresAt: refreshExpiry() },
    { returnDocument: 'after' },
  );
  if (!rotated) throw unauthorized('Session déjà renouvelée', 'REFRESH_INVALID');

  const user = await User.findById(session.userId);
  if (!user) throw unauthorized('Compte introuvable', 'REFRESH_INVALID');

  const sessionId = session._id.toString();
  return {
    accessToken: signAccessToken(user._id.toString(), user.role as Role, sessionId),
    refreshToken: formatRefreshToken(sessionId, secret),
  };
}

/** Déconnexion : supprime la session ; idempotent (204 même si déjà révoquée). */
export async function logout(refreshToken: string) {
  const parsed = parseRefreshToken(refreshToken);
  if (!parsed || !Types.ObjectId.isValid(parsed.sessionId)) return;
  await Session.deleteOne({ _id: parsed.sessionId, tokenHash: hashSecret(parsed.secret) });
}

export async function me(userId: string) {
  const user = await User.findById(userId);
  if (!user) throw unauthorized('Compte introuvable');
  return toUserDto(user);
}

/** Modifie le nom et/ou l'e-mail de l'utilisateur connecté (jamais son rôle). */
export async function updateMe(userId: string, input: z.infer<typeof updateMeBody>) {
  const user = await User.findById(userId);
  if (!user) throw unauthorized('Compte introuvable');

  if (input.email && input.email !== user.email && (await User.exists({ email: input.email }))) {
    throw conflict('Un compte existe déjà avec cette adresse', 'EMAIL_TAKEN');
  }
  if (input.name !== undefined) user.name = input.name;
  if (input.email !== undefined) user.email = input.email;
  await user.save(); // l'index unique protège aussi contre deux changements simultanés
  return toUserDto(user);
}

/**
 * Changement de mot de passe : l'ancien est exigé (un téléphone resté ouvert
 * ne suffit pas). Les AUTRES sessions sont révoquées ; celle-ci reste active.
 */
export async function changePassword(
  userId: string,
  currentSessionId: string,
  input: z.infer<typeof changePasswordBody>,
) {
  const user = await User.findById(userId).select('+passwordHash');
  if (!user) throw unauthorized('Compte introuvable');

  if (!(await argon2.verify(user.passwordHash, input.currentPassword))) {
    throw unprocessable('Mot de passe actuel incorrect', { currentPassword: ['Mot de passe actuel incorrect'] });
  }
  user.passwordHash = await hashPassword(input.newPassword);
  await user.save();
  await Session.deleteMany({ userId: user._id, _id: { $ne: currentSessionId } });
}
