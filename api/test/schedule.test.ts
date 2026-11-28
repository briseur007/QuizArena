import { describe, expect, it } from 'vitest';
import { Quiz } from '../src/modules/quizzes/quiz.model.js';
import { api, classroom, createQuiz, question, startAttempt } from './helpers.js';

const MIN = 60_000;
const inMinutes = (n: number) => new Date(Date.now() + n * MIN);

describe('Horaires d’ouverture d’un quiz', () => {
  it('l’enseignant enregistre les horaires ; ils sont renvoyés dans le quiz et les listes', async () => {
    const opensAt = inMinutes(60);
    const closesAt = inMinutes(90);
    const { teacher, student, course, quiz } = await classroom({ opensAt, closesAt });

    const full = await api().get(`/quizzes/${quiz.id}`).set(teacher.auth).expect(200);
    expect(full.body).toMatchObject({ opensAt: opensAt.toISOString(), closesAt: closesAt.toISOString() });

    const list = await api().get(`/courses/${course.id}/quizzes`).set(student.auth).expect(200);
    expect(list.body.items[0]).toMatchObject({ opensAt: opensAt.toISOString(), closesAt: closesAt.toISOString() });
  });

  it('sans horaires : opensAt et closesAt valent null (comportement inchangé)', async () => {
    const { student, course } = await classroom();
    const list = await api().get(`/courses/${course.id}/quizzes`).set(student.auth).expect(200);
    expect(list.body.items[0]).toMatchObject({ opensAt: null, closesAt: null });
  });

  it('avant l’ouverture : le quiz est visible mais ne peut pas démarrer (409 QUIZ_NOT_OPEN_YET)', async () => {
    const opensAt = inMinutes(30);
    const { student, quiz } = await classroom({ opensAt });

    const res = await api().post(`/quizzes/${quiz.id}/attempts`).set(student.auth).expect(409);
    expect(res.body.error).toMatchObject({ code: 'QUIZ_NOT_OPEN_YET', details: { opensAt: opensAt.toISOString() } });
    // Aucune question n'a été envoyée.
    expect(JSON.stringify(res.body)).not.toContain('Q1');
  });

  it('une fois l’heure d’ouverture passée, le quiz démarre', async () => {
    const { student, quiz } = await classroom({ opensAt: inMinutes(30) });
    await Quiz.updateOne({ _id: quiz.id }, { opensAt: inMinutes(-1) });
    const attempt = await startAttempt(student, quiz.id);
    expect(attempt.questions).toHaveLength(3);
  });

  it('le minuteur ne dépasse pas l’heure de fermeture', async () => {
    const closesAt = inMinutes(4); // quiz de 10 min, mais fermeture dans 4 min
    const { student, quiz } = await classroom({ closesAt });
    const attempt = await startAttempt(student, quiz.id);
    expect(new Date(attempt.expiresAt).getTime()).toBe(closesAt.getTime());
  });

  it('après l’heure de fermeture : fermé automatiquement, démarrage refusé (409 QUIZ_CLOSED)', async () => {
    const { teacher, student, course, quiz } = await classroom({ closesAt: inMinutes(30) });
    const closesAt = inMinutes(-1);
    await Quiz.updateOne({ _id: quiz.id }, { closesAt });

    const res = await api().post(`/quizzes/${quiz.id}/attempts`).set(student.auth).expect(409);
    expect(res.body.error.code).toBe('QUIZ_CLOSED');

    const list = await api().get(`/courses/${course.id}/quizzes`).set(teacher.auth).expect(200);
    expect(list.body.items[0].status).toBe('closed');
    const stored = await Quiz.findById(quiz.id).lean();
    expect(stored?.closedAt?.getTime()).toBe(closesAt.getTime());
  });

  it('les listes ferment aussi les quiz arrivés à échéance (« à faire » de l’étudiant)', async () => {
    const { student, quiz } = await classroom({ closesAt: inMinutes(30) });
    await Quiz.updateOne({ _id: quiz.id }, { closesAt: inMinutes(-1) });
    const todo = await api().get('/quizzes?todo=true').set(student.auth).expect(200);
    expect(todo.body.items).toHaveLength(0);
  });

  it('« à faire » : les quiz jouables passent avant ceux qui ouvrent plus tard', async () => {
    const { teacher, student, course } = await classroom({ opensAt: inMinutes(60) });
    const playable = await createQuiz(teacher, course.id);
    const todo = await api().get('/quizzes?todo=true').set(student.auth).expect(200);
    expect(todo.body.items).toHaveLength(2);
    expect(todo.body.items[0].id).toBe(playable.id);
  });

  it('fermeture avant l’ouverture : refusée (422)', async () => {
    const { teacher, course } = await classroom();
    const res = await api()
      .post(`/courses/${course.id}/quizzes`)
      .set(teacher.auth)
      .send({
        title: 'Quiz',
        durationMinutes: 10,
        maxAttempts: 1,
        questions: [question('Q1')],
        opensAt: inMinutes(60).toISOString(),
        closesAt: inMinutes(30).toISOString(),
      })
      .expect(422);
    expect(res.body.error.details.closesAt).toBeDefined();
  });

  it('date mal formée : refusée (422)', async () => {
    const { teacher, course } = await classroom();
    await api()
      .post(`/courses/${course.id}/quizzes`)
      .set(teacher.auth)
      .send({ title: 'Quiz', durationMinutes: 10, maxAttempts: 1, questions: [], opensAt: 'demain' })
      .expect(422);
  });

  it('publier un quiz dont la fermeture est déjà passée : refusé (422 INVALID_SCHEDULE)', async () => {
    const { teacher, course } = await classroom();
    const draft = await createQuiz(teacher, course.id, { publish: false, closesAt: inMinutes(-5) });
    const res = await api().post(`/quizzes/${draft.id}/publish`).set(teacher.auth).expect(422);
    expect(res.body.error.code).toBe('INVALID_SCHEDULE');
  });
});
