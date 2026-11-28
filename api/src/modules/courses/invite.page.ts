import type { Request, Response } from 'express';

const CODE = /^[A-Z0-9]{4,10}$/;

/**
 * GET /join/:code : page de secours d'un lien d'invitation ouvert dans un
 * navigateur (app non installée, ou lien pas encore associé à l'app). Elle
 * affiche le code à saisir dans l'app. Le code est validé avant d'être
 * inséré : aucun contenu de l'utilisateur n'arrive tel quel dans le HTML.
 */
export function invitePage(req: Request, res: Response) {
  const code = String(req.params.code ?? '').toUpperCase();
  const valid = CODE.test(code);
  res
    .status(valid ? 200 : 404)
    .type('html')
    .send(page(valid ? code : null));
}

function page(code: string | null) {
  const body = code
    ? `<h1>Rejoins ton cours sur QuizArena</h1>
    <p>Ouvre l’application QuizArena, connecte-toi en tant qu’étudiant, puis saisis ce code dans « Rejoindre un cours » :</p>
    <div class="code">${code}</div>`
    : `<h1>Lien d’invitation invalide</h1>
    <p>Demande un nouveau lien ou le code du cours à ton enseignant.</p>`;
  return `<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>QuizArena · Invitation</title>
  <style>
    body { margin: 0; font-family: system-ui, sans-serif; background: #f8f6f2; color: #1d1b26; }
    main { max-width: 420px; margin: 0 auto; padding: 48px 24px; text-align: center; }
    h1 { font-size: 22px; }
    p { color: #6b6878; line-height: 1.5; }
    .code { margin-top: 24px; padding: 18px; border-radius: 16px; background: #6544d8; color: #fff;
            font-size: 34px; font-weight: 700; letter-spacing: 6px; }
  </style>
</head>
<body><main>${body}</main></body>
</html>`;
}
