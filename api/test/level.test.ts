import { describe, expect, it } from 'vitest';
import { levelForPoints, pointsForLevel, progressFor } from '../src/modules/auth/level.js';
import { api, classroom, createQuiz, startAttempt, type TestUser } from './helpers.js';

/** Passe un quiz : [correct] bonnes réponses sur 3 (la bonne réponse de Qn est l'option n-1). */
async function play(student: TestUser, quizId: string, correct: number) {
  const attempt = await startAttempt(student, quizId);
  const answers = attempt.questions.map((q, i) => ({ questionId: q.id, optionIndex: i < correct ? i : 3 }));
  await api().post(`/attempts/${attempt.id}/submit`).set(student.auth).send({ answers }).expect(200);
}

const me = async (user: TestUser) => (await api().get('/auth/me').set(user.auth).expect(200)).body;

describe('Niveaux : paliers', () => {
  it('chaque niveau demande 10 points de plus que le précédent', () => {
    expect([1, 2, 3, 4, 5, 6, 10].map(pointsForLevel)).toEqual([0, 20, 50, 90, 140, 200, 540]);
  });

  it('niveau atteint selon les points', () => {
    expect(levelForPoints(0)).toBe(1);
    expect(levelForPoints(19)).toBe(1);
    expect(levelForPoints(20)).toBe(2);
    expect(levelForPoints(89)).toBe(3);
    expect(levelForPoints(90)).toBe(4);
    expect(progressFor(62)).toEqual({ level: 3, points: 62, levelPoints: 50, nextLevelPoints: 90 });
  });
});

describe('Niveaux : points de l’étudiant', () => {
  it('nouvel étudiant : niveau 1, 0 point, prochain palier à 20', async () => {
    const { student } = await classroom();
    expect(await me(student)).toMatchObject({ level: 1, points: 0, levelPoints: 0, nextLevelPoints: 20 });
  });

  it('1 point par bonne réponse, cumulé sur les quiz', async () => {
    const { teacher, student, course, quiz } = await classroom();
    const second = await createQuiz(teacher, course.id);
    await play(student, quiz.id, 2);
    await play(student, second.id, 3);
    expect((await me(student)).points).toBe(5);
  });

  it('plusieurs tentatives : seule la meilleure compte (pas de points empilés)', async () => {
    const { student, quiz } = await classroom({ maxAttempts: 3 });
    await play(student, quiz.id, 1);
    await play(student, quiz.id, 3);
    await play(student, quiz.id, 2);
    expect((await me(student)).points).toBe(3);
  });

  it('l’enseignant n’a pas de progression', async () => {
    const { teacher } = await classroom();
    expect(await me(teacher)).toMatchObject({ level: 1, points: 0 });
  });
});
