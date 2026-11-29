// Génère docs/design.pdf et docs/report.pdf à partir des
// sources HTML de ce dossier (Microsoft Edge ou Chrome en mode headless).
// Usage, depuis la racine du dépôt : node docs/src/build.mjs
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const src = dirname(fileURLToPath(import.meta.url));
const docs = resolve(src, '..');
const team = JSON.parse(readFileSync(join(src, 'team.json'), 'utf8'));
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

// Table des routes : reprise du README pour ne la maintenir qu'à un endroit.
function endpointsTable() {
  const readme = readFileSync(resolve(docs, '..', 'README.md'), 'utf8').split('\n');
  const start = readme.findIndex((l) => l.startsWith('| Méthode'));
  const rows = [];
  for (let i = start; i < readme.length && readme[i].startsWith('|'); i++) rows.push(readme[i]);
  // « \| » dans le README est un « | » échappé à l'intérieur d'une cellule.
  const cells = (l) =>
    l
      .slice(1, -1)
      .replaceAll(String.raw`\|`, '\u0000')
      .split('|')
      .map((c) => c.trim().replaceAll('\u0000', '|'));
  const md = (c) => esc(c).replace(/`([^`]+)`/g, '<code>$1</code>').replace(/\*\*([^*]+)\*\*/g, '<b>$1</b>').replace(/\*([^*]+)\*/g, '<em>$1</em>');
  const [head, , ...body] = rows;
  return `<table class="endpoints"><tr>${cells(head).map((c) => `<th>${md(c)}</th>`).join('')}</tr>${body
    .map((r) => `<tr>${cells(r).map((c) => `<td>${md(c)}</td>`).join('')}</tr>`)
    .join('')}</table>`;
}

const names = team.members.map((m) => esc(m.name)).join(' · ');
const fills = {
  TEAM: names,
  ROLES: `<table><tr><th>Membre</th><th>Rôles</th><th>Travail principal</th></tr>${team.members
    .map((m) => `<tr><td>${esc(m.name)}</td><td>${esc(m.roles)}</td><td>${esc(m.work)}</td></tr>`)
    .join('')}</table>${team.ai ? `<p class="small"><b>Outil :</b> ${esc(team.ai)}</p>` : ''}`,
  CONTRIBUTIONS: team.members.map((m) => `<h3>${esc(m.name)} — ${esc(m.roles)}</h3><p>${esc(m.contribution)}</p>`).join(''),
  BOARD: esc(team.board),
  API_TESTS: team.apiTests,
  APP_TESTS: team.appTests,
  ENDPOINTS: endpointsTable(),
};

const browsers = [
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  '/usr/bin/chromium',
  '/usr/bin/google-chrome',
];
const browser = browsers.find(existsSync);
if (!browser) throw new Error('Edge ou Chrome introuvable');

mkdirSync(join(src, 'out'), { recursive: true });
for (const name of ['design', 'report']) {
  let html = readFileSync(join(src, `${name}.html`), 'utf8');
  html = html.replace(/<!--([A-Z_0-9]+)-->/g, (all, key) => (key in fills ? String(fills[key]) : ''));
  // La page générée vit dans out/ : on garde les chemins relatifs justes.
  html = html.replace('<head>', `<head><base href="${pathToFileURL(src + '/').href}">`);
  const page = join(src, 'out', `${name}.html`);
  writeFileSync(page, html);
  const pdf = join(docs, `${name}.pdf`);
  execFileSync(browser, [
    '--headless=new', '--disable-gpu', '--no-pdf-header-footer', '--allow-file-access-from-files',
    `--print-to-pdf=${pdf}`, pathToFileURL(page).href,
  ], { stdio: 'ignore' });
  console.log(`${name}.pdf`);
}
