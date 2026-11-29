import type { AddressInfo } from 'node:net';
import type { Server } from 'node:http';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { listenerCount } from '../src/modules/live/live.bus.js';
import { api, app, classroom, createQuiz, registerUser, startAttempt, type TestUser } from './helpers.js';

// Le flux SSE reste ouvert : on passe par un vrai serveur HTTP et fetch.
let server: Server;
let baseUrl: string;

beforeAll(async () => {
  server = await new Promise<Server>((resolve) => {
    const s = app.listen(0, () => resolve(s));
  });
  baseUrl = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
});

afterAll(async () => {
  server.closeAllConnections();
  await new Promise((resolve) => server.close(resolve));
});

interface SseEvent {
  event: string;
  data: Record<string, unknown>;
}

/** Ouvre le flux d'un quiz et lit les événements au fil de l'eau. */
async function openStream(user: TestUser, quizId: string) {
  const controller = new AbortController();
  const res = await fetch(`${baseUrl}/quizzes/${quizId}/live`, { headers: user.auth, signal: controller.signal });
  const reader = res.body!.getReader();
  const decoder = new TextDecoder();
  let buffer = '';

  async function next(): Promise<SseEvent> {
    for (;;) {
      const end = buffer.indexOf('\n\n');
      if (end >= 0) {
        const block = buffer.slice(0, end);
        buffer = buffer.slice(end + 2);
        const event = /^event: (.+)$/m.exec(block)?.[1];
        const data = /^data: (.+)$/m.exec(block)?.[1];
        if (event && data) return { event, data: JSON.parse(data) };
        continue; // commentaire (heartbeat) ou directive retry seule
      }
      const { value, done } = await reader.read();
      if (done) throw new Error('flux fermé');
      buffer += decoder.decode(value, { stream: true });
    }
  }

  return { res, next, close: () => controller.abort() };
}

describe('Temps réel : flux SSE d’un quiz', () => {
  it('l’enseignant reçoit « tentative commencée » puis « copie remise »', async () => {
    const { teacher, student, quiz } = await classroom();
    const stream = await openStream(teacher, quiz.id);
    expect(stream.res.status).toBe(200);
    expect(stream.res.headers.get('content-type')).toContain('text/event-stream');
    expect((await stream.next()).event).toBe('ready');

    const attempt = await startAttempt(student, quiz.id);
    expect(await stream.next()).toMatchObject({ event: 'attempt_started', data: { quizId: quiz.id } });

    await api().post(`/attempts/${attempt.id}/submit`).set(student.auth).send({ answers: [] }).expect(200);
    const submitted = await stream.next();
    expect(submitted).toMatchObject({ event: 'attempt_submitted', data: { type: 'attempt_submitted' } });
    // Aucune donnée d'étudiant dans l'événement : l'app recharge les routes protégées.
    expect(Object.keys(submitted.data).sort()).toEqual(['at', 'quizId', 'type']);
    stream.close();
  });

  it('un étudiant inscrit suit le classement ; la fermeture du quiz est annoncée', async () => {
    const { teacher, student, quiz } = await classroom();
    const stream = await openStream(student, quiz.id);
    expect((await stream.next()).event).toBe('ready');

    await api().post(`/quizzes/${quiz.id}/close`).set(teacher.auth).expect(200);
    expect((await stream.next()).event).toBe('quiz_closed');
    stream.close();
  });

  it('se désabonne quand l’appareil se déconnecte', async () => {
    const { teacher, quiz } = await classroom();
    const stream = await openStream(teacher, quiz.id);
    await stream.next();
    expect(listenerCount(quiz.id)).toBe(1);

    stream.close();
    await expect.poll(() => listenerCount(quiz.id)).toBe(0);
  });

  it('autorisation : 401 sans jeton, 404 pour un autre enseignant ou un étudiant non inscrit', async () => {
    const { quiz } = await classroom();
    await api().get(`/quizzes/${quiz.id}/live`).expect(401);

    const otherTeacher = await registerUser('teacher');
    await api().get(`/quizzes/${quiz.id}/live`).set(otherTeacher.auth).expect(404);
    const outsider = await registerUser('student');
    await api().get(`/quizzes/${quiz.id}/live`).set(outsider.auth).expect(404);
    expect(listenerCount(quiz.id)).toBe(0);
  });

  it('un brouillon n’est pas visible des étudiants (404)', async () => {
    const { student, course, teacher } = await classroom();
    const draft = await createQuiz(teacher, course.id, { publish: false });
    await api().get(`/quizzes/${draft.id}/live`).set(student.auth).expect(404);
  });
});
