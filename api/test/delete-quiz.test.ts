import { describe, expect, it } from 'vitest';
import { Attempt } from '../src/modules/attempts/attempt.model.js';
import { Question } from '../src/modules/quizzes/question.model.js';
import { api, classroom, createQuiz, registerUser, startAttempt } from './helpers.js';

describe('Suppression d’un quiz (enseignant)', () => {
  it('supprime le quiz, ses questions et ses tentatives (204)', async () => {
    const { teacher, student, course, quiz } = await classroom();
    const attempt = await startAttempt(student, quiz.id);
    await api().post(`/attempts/${attempt.id}/submit`).set(student.auth).send({ answers: [] }).expect(200);

    await api().delete(`/quizzes/${quiz.id}`).set(teacher.auth).expect(204);

    await api().get(`/quizzes/${quiz.id}`).set(teacher.auth).expect(404);
    expect(await Question.countDocuments({ quizId: quiz.id })).toBe(0);
    expect(await Attempt.countDocuments({ quizId: quiz.id })).toBe(0);
    // Disparaît des listes, côté enseignant comme côté étudiant.
    const teacherList = await api().get(`/courses/${course.id}/quizzes`).set(teacher.auth).expect(200);
    expect(teacherList.body.items).toHaveLength(0);
    const studentList = await api().get(`/courses/${course.id}/quizzes`).set(student.auth).expect(200);
    expect(studentList.body.items).toHaveLength(0);
    await api().get(`/attempts/${attempt.id}`).set(student.auth).expect(404);
  });

  it('les points de l’étudiant sont recalculés sans le quiz supprimé', async () => {
    const { teacher, student, course, quiz } = await classroom();
    const other = await createQuiz(teacher, course.id);
    for (const id of [quiz.id, other.id]) {
      const attempt = await startAttempt(student, id);
      const answers = attempt.questions.map((q, i) => ({ questionId: q.id, optionIndex: i })); // 3/3
      await api().post(`/attempts/${attempt.id}/submit`).set(student.auth).send({ answers }).expect(200);
    }
    expect((await api().get('/auth/me').set(student.auth)).body.points).toBe(6);

    await api().delete(`/quizzes/${quiz.id}`).set(teacher.auth).expect(204);
    expect((await api().get('/auth/me').set(student.auth)).body.points).toBe(3);
  });

  it('un brouillon se supprime aussi', async () => {
    const { teacher, course } = await classroom();
    const draft = await createQuiz(teacher, course.id, { publish: false });
    await api().delete(`/quizzes/${draft.id}`).set(teacher.auth).expect(204);
  });

  it('réservé à l’enseignant propriétaire : 403 étudiant, 404 autre enseignant', async () => {
    const { student, quiz } = await classroom();
    const other = await registerUser('teacher');
    await api().delete(`/quizzes/${quiz.id}`).set(student.auth).expect(403);
    await api().delete(`/quizzes/${quiz.id}`).set(other.auth).expect(404);
  });
});
