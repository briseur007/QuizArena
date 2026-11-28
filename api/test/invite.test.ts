import { describe, expect, it } from 'vitest';
import { api, createCourse, joinCourse, registerUser } from './helpers.js';

describe('Invitation : nouveau code et lien', () => {
  it('l’enseignant génère un nouveau code : l’ancien ne marche plus, les inscrits restent inscrits', async () => {
    const teacher = await registerUser('teacher');
    const enrolled = await registerUser('student');
    const latecomer = await registerUser('student');
    const course = await createCourse(teacher);
    await joinCourse(enrolled, course.code);

    const res = await api().post(`/courses/${course.id}/code`).set(teacher.auth).expect(200);
    expect(res.body.id).toBe(course.id);
    expect(res.body.code).toMatch(/^[A-Z0-9]{6}$/);
    expect(res.body.code).not.toBe(course.code);

    // Ancien code refusé, nouveau accepté.
    const old = await api().post('/courses/join').set(latecomer.auth).send({ code: course.code }).expect(404);
    expect(old.body.error.code).toBe('COURSE_CODE_UNKNOWN');
    await joinCourse(latecomer, res.body.code);

    // L'étudiant déjà inscrit voit toujours le cours.
    const mine = await api().get('/courses').set(enrolled.auth).expect(200);
    expect(mine.body.items.map((c: { id: string }) => c.id)).toEqual([course.id]);
  });

  it('nouveau code : réservé à l’enseignant propriétaire (403 étudiant, 404 autre enseignant)', async () => {
    const teacher = await registerUser('teacher');
    const other = await registerUser('teacher');
    const student = await registerUser('student');
    const course = await createCourse(teacher);
    await api().post(`/courses/${course.id}/code`).set(student.auth).expect(403);
    await api().post(`/courses/${course.id}/code`).set(other.auth).expect(404);
  });

  it('déjà inscrit : 409 avec l’identifiant du cours (pour y emmener l’étudiant)', async () => {
    const teacher = await registerUser('teacher');
    const student = await registerUser('student');
    const course = await createCourse(teacher);
    await joinCourse(student, course.code);
    const res = await api().post('/courses/join').set(student.auth).send({ code: course.code }).expect(409);
    expect(res.body.error).toMatchObject({ code: 'ALREADY_ENROLLED', details: { courseId: course.id } });
  });

  it('page de secours du lien : affiche le code', async () => {
    const res = await api().get('/join/mobl3a').expect(200);
    expect(res.headers['content-type']).toContain('text/html');
    expect(res.text).toContain('MOBL3A');
  });

  it('page de secours : un code invalide n’est jamais recopié dans la page (404)', async () => {
    const res = await api().get('/join/%3Cscript%3Ealert(1)%3C%2Fscript%3E').expect(404);
    expect(res.text).not.toContain('<script>');
    expect(res.text).toContain('invalide');
  });
});
