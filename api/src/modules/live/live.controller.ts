import type { Request, Response } from 'express';
import { currentUser } from '../../middlewares/auth.js';
import { idParams } from '../../utils/validation.js';
import { findVisibleQuiz } from '../quizzes/quizzes.service.js';
import { type LiveEvent, subscribe } from './live.bus.js';

/** Commentaire SSE envoyé régulièrement : garde la connexion ouverte à travers les proxys. */
export const HEARTBEAT_MS = 20_000;

/**
 * GET /quizzes/:id/live — flux Server-Sent Events du quiz.
 *
 * Mêmes droits que le classement : enseignant propriétaire ou étudiant inscrit
 * (404 sinon, avant d'ouvrir le flux). Les événements ne contiennent aucune
 * donnée sensible : juste le type et l'heure ; l'app recharge ensuite les
 * routes habituelles, qui appliquent leurs propres règles.
 */
export async function stream(req: Request, res: Response) {
  const quiz = await findVisibleQuiz(idParams.parse(req.params).id, currentUser(req));
  const quizId = quiz._id.toString();

  res.status(200).set({
    'Content-Type': 'text/event-stream; charset=utf-8',
    'Cache-Control': 'no-cache, no-transform',
    Connection: 'keep-alive',
    'X-Accel-Buffering': 'no', // pas de mise en tampon par un proxy nginx
  });
  res.flushHeaders();

  const send = (event: LiveEvent) => res.write(`event: ${event.type}\ndata: ${JSON.stringify(event)}\n\n`);
  // `retry` : délai de reconnexion conseillé ; `ready` : l'abonnement est actif.
  res.write(`retry: 5000\nevent: ready\ndata: ${JSON.stringify({ quizId, status: quiz.status })}\n\n`);

  const unsubscribe = subscribe(quizId, send);
  const heartbeat = setInterval(() => res.write(': ping\n\n'), HEARTBEAT_MS);
  req.on('close', () => {
    clearInterval(heartbeat);
    unsubscribe();
  });
}
