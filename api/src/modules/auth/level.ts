/**
 * Progression de l'étudiant (« Niveau 3 · 62 points »).
 *
 * Points : 1 par bonne réponse, en ne gardant que la meilleure tentative de
 * chaque quiz (refaire un quiz ne permet pas d'empiler des points).
 * Niveaux : chaque palier demande 10 points de plus que le précédent.
 *
 *   niveau  1   2   3   4    5    6    7    8    9   10
 *   points  0  20  50  90  140  200  270  350  440  540
 */
export const LEVEL_STEP = 10;

/** Points cumulés nécessaires pour atteindre [level]. */
export function pointsForLevel(level: number): number {
  return (LEVEL_STEP / 2) * (level - 1) * (level + 2);
}

export function levelForPoints(points: number): number {
  let level = 1;
  while (pointsForLevel(level + 1) <= points) level++;
  return level;
}

export interface Progress {
  level: number;
  points: number;
  /** Points du début du niveau actuel et du niveau suivant (barre de progression). */
  levelPoints: number;
  nextLevelPoints: number;
}

export function progressFor(points: number): Progress {
  const level = levelForPoints(points);
  return { level, points, levelPoints: pointsForLevel(level), nextLevelPoints: pointsForLevel(level + 1) };
}
