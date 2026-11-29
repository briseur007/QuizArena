# QuizArena — quiz en classe (T17)

> Les enseignants créent des quiz chronométrés ; les étudiants rejoignent un cours avec un code, répondent une fois, et obtiennent leur note instantanément, corrigée par le serveur.

Projet *Advanced Mobile Development — Year 3*. Stack : **Flutter + BLoC** (app) · **Node.js + Express + MongoDB** (API).

## Équipe

| Membre | Rôle(s) |
|---|---|
| OUEDRAOGO Akram Mu'min | Chef de projet · API · App · Qualité · Déploiement |
| N'ZOMBIE Rodrigue | Idées pour le design de l'app · testeur de l'APK |
| KAFANDO Arsène | Quality lead · tests et vérification des versions |
| ILBOUDOU John | Product / UX lead, avec Rodrigue N'ZOMBIE |

L'application a aussi été développée avec l'aide d'un assistant de code IA (voir [Utilisation de l'IA](#utilisation-de-lia)).

## Liens

- **Télécharger l'app Android** : [QuizArena.apk](https://github.com/briseur007/QuizArena/releases/latest/download/QuizArena.apk) · [page des versions](https://github.com/briseur007/QuizArena/releases)
- **API en ligne** : https://quizarena-api-u7n3.onrender.com (contrôle : [`/health`](https://quizarena-api-u7n3.onrender.com/health))
- **Documents** : [conception](docs/design.pdf) · [rapport final](docs/report.pdf) · [captures d'écran](docs/screenshots/)

## Installer l'app sur un téléphone

1. Sur le téléphone Android (version 7.0 ou plus), ouvrir le lien **Télécharger l'app Android** ci-dessus dans le navigateur.
2. Ouvrir le fichier `QuizArena.apk` téléchargé. Android demande d'**autoriser l'installation d'applications inconnues** pour le navigateur : l'activer, puis revenir.
3. Toucher **Installer**. Si Play Protect affiche « Appli inconnue » : **Plus de détails → Installer quand même** (normal pour une app hors Play Store).
4. Ouvrir **QuizArena**, choisir **Étudiant** ou **Enseignant**, se connecter avec un compte de démo (voir [Comptes de test](#comptes-de-test)).

La première connexion peut prendre 30 à 60 secondes : le serveur gratuit de Render se met en veille après 15 minutes sans visite et se réveille à la première requête.

**Publier une nouvelle version** : construire l'APK (voir [Déploiement](#déploiement-a14)), puis sur GitHub **Releases → Draft a new release**, créer le tag (`v1.1`…) et joindre l'APK renommé **`QuizArena.apk`** : le lien ci-dessus pointe toujours vers la dernière version publiée.

## Le sujet (fiche T17)

- **Acteurs** : enseignant, étudiant.
- **Ressources** : `courses`, `quizzes`, `questions`, `attempts` (+ `users`).
- **Fonctionnalités** : l'enseignant crée des quiz (QCM, minuteur) ; les étudiants rejoignent un cours avec un code ; un seul passage par quiz ; correction automatique côté serveur ; résultats par question et par étudiant ; classement.
- **Règles serveur** : les bonnes réponses ne sont **jamais** envoyées au client avant la soumission ; le minuteur est appliqué **par le serveur** ; une tentative par étudiant sauf autorisation.
- **Fonctionnalité avancée suggérée** : mode quiz en direct (temps réel, WebSocket/SSE).

## Structure

```
api/                 API Node.js (src/, test/, package.json, .env.example)
app/                 App Flutter (lib/, test/, pubspec.yaml)
docs/                design.pdf, report.pdf, screenshots/ (sources : docs/src, régénérer avec node docs/src/build.mjs)
.github/workflows/   CI
```

## Lancer en local

### API

Prérequis : Node.js 24+, et MongoDB (local, ou une base gratuite MongoDB Atlas).

```powershell
cd api
copy .env.example .env    # puis remplir MONGODB_URI et JWT_ACCESS_SECRET (≥ 32 caractères)
npm install
npm run seed              # données de démo + comptes de test (voir plus bas)
npm run dev               # http://localhost:3000/health
npm test                  # tests d'intégration (MongoDB en mémoire, aucune base à installer)
```

`api/requests.http` contient toutes les requêtes, prêtes à envoyer avec l'extension VS Code *REST Client*.

Structure de l'API (une couche par rôle, un module par ressource) :

```
src/
  app.ts, routes.ts      middlewares (helmet, CORS, limite de taille, rate limiting) et table de routage
  config/env.ts          variables d'environnement validées au démarrage (Zod)
  middlewares/           authentification JWT, contrôle de rôle, format d'erreur unique
  modules/
    auth/                users, sessions (refresh tokens hachés, rotation)
    courses/             courses, enrollments (code d'invitation)
    quizzes/             quizzes, questions (brouillon → publication), rapport
    attempts/            attempts : démarrage, minuteur serveur, correction, classement
  seed.ts                données de démonstration
```

Chaque module : `*.model.ts` (Mongoose + index), `*.schemas.ts` (Zod), `*.service.ts` (règles métier et autorisation objet), `*.controller.ts` (HTTP).

### App

```powershell
cd app
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:3000   # émulateur Android
flutter run -d chrome --web-port 5050 --dart-define=API_URL=http://localhost:3000   # test rapide dans Chrome
flutter test
```

En debug, Android autorise le HTTP non chiffré (`usesCleartextTraffic`, uniquement dans le manifeste `src/debug`) pour joindre l'API locale ; la version release n'accepte que HTTPS. Dans un navigateur large, l'app garde une largeur de téléphone (480 px maximum).

Structure de l'app (Clean Architecture, feature first) :

```
lib/
  core/        thème (couleurs de la maquette Figma), widgets partagés, réseau (Dio,
               rafraîchissement des jetons), stockage, DI (get_it), routeur (go_router)
  features/
    auth/      connexion, inscription, session (AuthBloc), profil et modification des informations
    courses/   écrans 02 et 06, rejoindre/créer un cours, lien d'invitation, cache hors ligne
    quizzes/   éditeur (07, bonne réponse, horaires d'ouverture), rapport (08), listes de quiz
    attempts/  passage du quiz (03), résultats (04), classement (05)
```

Chaque feature a trois couches : `domain` (entités + contrats, sans Flutter ni Dio), `data` (modèles JSON, sources, implémentations), `presentation` (blocs, pages, widgets).

## Comptes et mots de passe

- **Inscription** : nom (2 caractères minimum), e-mail unique, rôle (étudiant ou enseignant), mot de passe de **8 caractères minimum** (128 maximum), à **retaper** pour confirmation. L'app vérifie la confirmation ; le serveur revérifie la longueur.
- **Stockage** : les mots de passe sont hachés avec **Argon2id**, jamais stockés ni renvoyés en clair. Les refresh tokens sont conservés sous forme d'empreinte SHA-256.
- **Profil → Modifier mes informations** (tous les comptes) : changer son nom et son e-mail (409 si l'e-mail est déjà pris). Le rôle ne peut pas être modifié.
- **Changer de mot de passe** : saisir le mot de passe actuel, puis le nouveau deux fois. Le nouveau doit faire 8 caractères minimum et être différent de l'actuel. Les autres appareils connectés sont déconnectés.
- **Connexion** : on choisit son rôle avant de se connecter ; un compte enseignant ne peut pas se connecter côté étudiant, et inversement. Après trop d'essais, le serveur répond 429.

## Endpoints

Toutes les listes sont paginées : `?page=&limit=` (limite max 50), réponse `{ items, page, limit, total }`. Erreurs : `{ error: { code, message, details? } }`. Authentification : `Authorization: Bearer <accessToken>`.

Codes d'erreur : **401** non connecté, **403** mauvais rôle (ex. un étudiant qui crée un cours), **404** ressource inexistante *ou appartenant à quelqu'un d'autre* (on ne révèle pas son existence), **409** conflit métier (`code` précis dans la réponse), **422** validation (`details` par champ), **429** trop de tentatives de connexion.

| Méthode | Chemin | Rôle | Succès | Erreurs principales |
|---|---|---|---|---|
| GET | /health | public | 200 | — |
| POST | /auth/register | public | 201 `{user, accessToken, refreshToken}` | 409 e-mail pris, 422 |
| POST | /auth/login | public | 200 `{user, accessToken, refreshToken}` | 401, 422, 429 |
| POST | /auth/refresh | public (refresh token) | 200 nouvelle paire (rotation) | 401 |
| POST | /auth/logout | détenteur du refresh token | 204 (révoque la session, idempotent) | 422 |
| GET | /auth/me | connecté | 200 `user` (`id, name, email, role`, et la progression `level, points, levelPoints, nextLevelPoints`) | 401 |
| PATCH | /auth/me | connecté | 200 `user` (nom et/ou e-mail ; le rôle est ignoré) | 401, 409 `EMAIL_TAKEN`, 422 |
| PATCH | /auth/me/password | connecté | 204 (révoque les autres sessions) | 401, 422 mot de passe actuel incorrect, 429 |
| GET | /courses?q= | étudiant : rejoints · enseignant : créés | 200 page de `Course` (recherche par nom) | 401, 422 |
| POST | /courses | enseignant | 201 `Course` (code généré) | 403, 422 |
| POST | /courses/join | étudiant | 200 `Course` | 404 `COURSE_CODE_UNKNOWN`, 409 `ALREADY_ENROLLED` (`details.courseId`) |
| POST | /courses/:id/code | enseignant propriétaire | 200 `Course` avec un nouveau code (l'ancien ne marche plus, les inscrits restent) | 403, 404 |
| GET | /join/:code | public | 200 page HTML qui affiche le code (lien d'invitation ouvert hors de l'app) | 404 code invalide |
| GET | /courses/:id/quizzes | membre / propriétaire du cours | 200 page de `Quiz` (étudiant : publiés seulement) | 404 |
| POST | /courses/:id/quizzes | enseignant propriétaire | 201 quiz complet (brouillon) | 403, 404, 422 |
| GET | /courses/:id/leaderboard | membre / propriétaire du cours | 200 `{title, participants, entries[]}` cumul du cours | 404 |
| GET | /quizzes?todo=true | étudiant | 200 quiz ouverts encore jouables | 401 |
| GET | /quizzes?status=open\|closed\|draft | enseignant | 200 ses quiz filtrés | 422 |
| GET | /quizzes/:id | enseignant propriétaire | 200 quiz avec `correctIndex` | 403, 404 |
| PATCH | /quizzes/:id | enseignant propriétaire | 200 quiz complet | 403, 404, 409 `QUIZ_PUBLISHED`, 422 |
| DELETE | /quizzes/:id | enseignant propriétaire | 204 (supprime aussi questions et tentatives ; points recalculés) | 403, 404 |
| POST | /quizzes/:id/publish | enseignant propriétaire | 200 `Quiz` | 404, 409, 422 `QUIZ_INCOMPLETE` / `INVALID_SCHEDULE` |
| POST | /quizzes/:id/close | enseignant propriétaire | 200 `Quiz` (résultats définitifs) | 404, 409 |
| GET | /quizzes/:id/report | enseignant propriétaire | 200 `{questions[], submissions[], average…}` | 403, 404 |
| GET | /quizzes/:id/live | membre / propriétaire du cours | 200 flux `text/event-stream` : `ready`, `attempt_started`, `attempt_submitted`, `quiz_closed` | 401, 404 |
| GET | /quizzes/:id/leaderboard | membre / propriétaire du cours | 200 `{title, participants, entries[]}` (score puis durée, `isMe`) | 404 |
| POST | /quizzes/:id/attempts | étudiant inscrit | 201 tentative **sans les bonnes réponses**, `expiresAt`, `serverTime` · 200 si reprise | 403, 404, 409 `NO_ATTEMPT_LEFT` / `QUIZ_CLOSED` / `QUIZ_NOT_OPEN_YET` |
| PUT | /attempts/:id/answers | étudiant propriétaire | 204 | 404, 409 `ATTEMPT_EXPIRED` / `ATTEMPT_SUBMITTED`, 422 |
| POST | /attempts/:id/submit | étudiant propriétaire | 200 résultat corrigé | 404, 409 `ATTEMPT_SUBMITTED` |
| GET | /attempts/:id | étudiant propriétaire ou enseignant du cours | 200 résultat + corrections | 404, 409 `ATTEMPT_IN_PROGRESS` |
| GET | /attempts/me/latest | étudiant | 200 dernier résultat | 404 `NO_RESULT` |

**Règles serveur T17** : la bonne réponse n'est jamais renvoyée avant la remise ; le minuteur est appliqué par le serveur (`expiresAt` fixé au démarrage, réponses refusées après, remise tardive corrigée avec les seules réponses enregistrées à temps) ; une tentative par étudiant sauf si `maxAttempts > 1`.

**Horaires d'ouverture** (facultatifs, champs `opensAt` et `closesAt` du quiz, en ISO 8601) : avant `opensAt`, le quiz est visible mais ne peut pas démarrer (409 `QUIZ_NOT_OPEN_YET`, aucune question envoyée) ; à `closesAt`, il se ferme tout seul ; la fin d'une tentative ne dépasse jamais `closesAt`, donc tout le monde a fini à l'heure de fermeture. Sans horaires, le quiz est jouable de la publication à la fermeture manuelle.

## Temps réel (fonctionnalité avancée)

- Quand un étudiant commence ou remet un quiz, ou que l'enseignant le ferme, le **rapport de l'enseignant** et le **classement** se mettent à jour sur les autres téléphones, sans rafraîchir. Une pastille **EN DIRECT** s'affiche sur le rapport ; raccourci « En direct » sur l'accueil enseignant.
- Technique : **Server-Sent Events** (`GET /quizzes/:id/live`). Les événements ne contiennent ni nom ni note : l'app recharge les routes habituelles, qui appliquent leurs propres règles. Battement toutes les 20 s, reconnexion automatique (1 s → 30 s), regroupement des rafales de remises.
- Code : `api/src/modules/live/` (bus d'événements et route SSE), `app/lib/core/live/` (client, reconnexion). Sur la version web, rechargement toutes les 10 s.

## Thème clair et sombre

- **Bouton soleil / lune** en haut de l'écran de connexion et des accueils : bascule entre le mode jour et le mode nuit.
- **Profil → Apparence** : *Clair*, *Sombre* ou *Auto* (suit le thème du téléphone).
- Le choix est mémorisé sur l'appareil, même après une déconnexion. Les deux palettes sont définies dans `app/lib/core/theme/app_colors.dart`.

## Niveaux et points

- **1 point par bonne réponse.** Pour chaque quiz, seule la **meilleure tentative** compte : refaire un quiz ne permet pas d'empiler des points.
- **Chaque niveau demande 10 points de plus que le précédent** :

  | Niveau | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
  |---|---|---|---|---|---|---|---|---|---|---|
  | Points cumulés | 0 | 20 | 50 | 90 | 140 | 200 | 270 | 350 | 440 | 540 |

- Le calcul est fait par le serveur à partir des notes enregistrées (`api/src/modules/auth/level.ts`) ; l'app affiche le niveau sur l'accueil et une barre de progression dans le profil, mise à jour après chaque quiz. Les enseignants n'ont pas de niveau.

## Supprimer des quiz (enseignant)

- Sur l'accueil, **appui long** sur un quiz (ou lien **Sélectionner**) : mode sélection. Toucher coche ou décoche ; **Tout** / **Annuler**.
- **Supprimer** demande confirmation et annonce le nombre de remises d'étudiants concernées.
- La suppression est définitive : questions et tentatives sont effacées, le quiz disparaît chez les étudiants, et leurs points et classements sont recalculés.

## Inviter des étudiants

- Sur la carte du cours, l'enseignant touche **Inviter**. Il obtient le **code** (à écrire au tableau) et un **lien** à partager : WhatsApp ou SMS depuis le téléphone, copie depuis le web.
- L'étudiant clique sur le lien. S'il n'est pas connecté, il passe par la connexion ou l'inscription (un bandeau rappelle l'invitation), puis il est inscrit au cours automatiquement et arrive sur ses quiz. S'il est déjà inscrit, le cours s'ouvre simplement.
- Si le code a circulé hors de la classe, **Générer un nouveau code** invalide l'ancien code et l'ancien lien ; les étudiants inscrits restent inscrits.
- Sur le web, le lien ouvre l'app (`…/#/join/MOBL3A`). Sur l'APK, il pointe vers l'API (`…/join/MOBL3A`), qui affiche le code à saisir ; l'ouverture directe de l'app (Android App Links) viendra après le déploiement.

## Comptes de test

Créés par `npm run seed`. Mot de passe de tous les comptes : **`QuizArena2026!`** (données de démonstration uniquement).

| Rôle | E-mail | Contenu |
|---|---|---|
| Enseignant | nikiema@quizarena.bf | cours « Développement mobile » (code `MOBL3A`), quiz ouvert « Flutter & BLoC », brouillon « API & sécurité » |
| Enseignant | traore@quizarena.bf | cours « Bases de données » (code `BDDL3A`), quiz « SQL de base » |
| Étudiante | amina@quizarena.bf | inscrite aux 2 cours, « Flutter & BLoC » **à faire** (pour la démo en direct) |
| Étudiants | fatou@, ibrahim@, moussa@, sarah@quizarena.bf | ont déjà passé « Flutter & BLoC » (classement rempli) |

## Tests

- **API** : `npm test` dans `api/`, 95 tests (auth et profil, niveaux et points, suppression de quiz, temps réel SSE, cours et invitations, quiz, horaires d'ouverture, tentatives et minuteur, erreurs), sur une base MongoDB en mémoire.
- **App** : `flutter test` dans `app/`, 133 tests (blocs avec bloc_test et mocktail, temps réel, niveaux, thème clair et sombre, sélection et suppression de quiz, formulaires, éditeur de quiz et horaires, lien d'invitation et redirections, formats de date, erreurs réseau).
- La CI GitHub Actions lance les deux suites, `flutter analyze` et la vérification du format à chaque push et à chaque pull request.

## Déploiement (A14)

**En place** : base **MongoDB Atlas** (cluster gratuit M0, Paris) et API sur **Render** (offre gratuite, Francfort), décrite par [`render.yaml`](render.yaml).

1. **MongoDB Atlas** : cluster gratuit, utilisateur de base, accès réseau `0.0.0.0/0` (Render n'a pas d'IP fixe), URI `mongodb+srv://…/quizarena?…`.
2. **Render** : **New → Blueprint** sur ce dépôt. `render.yaml` crée le service (dossier `api`, build `npm ci --include=dev && npm run build`, démarrage `npm start`, contrôle `/health`) ; `JWT_ACCESS_SECRET` est généré par Render, seule `MONGODB_URI` est demandée.
3. **Données de démo** : depuis un poste, avec l'URI d'Atlas dans un fichier `api/.env.atlas` (ignoré par Git) : `npx tsx --env-file=.env.atlas src/seed.ts`.
4. **APK** : `flutter build apk --release --dart-define=API_URL=https://quizarena-api-u7n3.onrender.com`. La signature utilise `app/android/key.properties` et une clé `.jks` gardées hors du dépôt (sans elles, la construction se rabat sur la clé de debug).

## Limites connues

- Le jeton d'accès reste valide jusqu'à son expiration (15 min) après une déconnexion ; seule la session (refresh token) est révoquée immédiatement.
- Temps réel : le bus d'événements est en mémoire, donc valable pour une seule instance de l'API (cas de l'offre gratuite de Render) ; le jeton n'est vérifié qu'à l'ouverture du flux.
- Offre gratuite de Render : le serveur s'endort après 15 minutes d'inactivité (premier appel lent, 30 à 60 s).
- Le lien d'invitation ouvre l'app sur le web ; sur Android, il affiche une page avec le code à saisir (l'ouverture directe de l'app via Android App Links n'est pas configurée).

## Utilisation de l'IA

Conformément à la section 8 du *Project Book*, nous signalons que ce projet a été réalisé avec l'aide d'un **assistant de code IA (Claude Code, d'Anthropic)**, utilisé pour :

- proposer du code (API, app Flutter) et des tests, à partir de nos choix de conception et de la maquette Figma ;
- relire les règles de sécurité et l'autorisation ;
- rédiger la documentation (ce README, le document de conception, le rapport) et les schémas.

Tout le code a été relu, testé (tests automatisés, émulateur et téléphone) et adapté par l'équipe, qui reste responsable de chaque ligne et peut l'expliquer et la modifier. La plupart des commits portent la mention `Co-Authored-By: Claude`, visible dans l’historique GitHub.
