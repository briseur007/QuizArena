import { EventEmitter } from 'node:events';

/**
 * Fonctionnalité avancée « temps réel » : bus d'événements par quiz.
 *
 * Les services publient ce qui change (tentative commencée, copie remise,
 * quiz fermé) ; la route SSE `GET /quizzes/:id/live` relaie ces événements aux
 * appareils connectés, qui rechargent alors le rapport ou le classement.
 *
 * Le bus est en mémoire : suffisant pour une seule instance (offre gratuite de
 * Render). Avec plusieurs instances, il faudrait un relais partagé (Redis
 * pub/sub, change streams MongoDB).
 */
export type LiveEventType = 'attempt_started' | 'attempt_submitted' | 'quiz_closed';

export interface LiveEvent {
  type: LiveEventType;
  quizId: string;
  at: string;
}

const bus = new EventEmitter();
bus.setMaxListeners(0); // un écouteur par appareil connecté : pas de plafond arbitraire

export function publish(quizId: string, type: LiveEventType) {
  const event: LiveEvent = { type, quizId, at: new Date().toISOString() };
  bus.emit(quizId, event);
}

/** Abonne [listener] aux événements du quiz ; renvoie la fonction de désabonnement. */
export function subscribe(quizId: string, listener: (event: LiveEvent) => void): () => void {
  bus.on(quizId, listener);
  return () => bus.off(quizId, listener);
}

export const listenerCount = (quizId: string) => bus.listenerCount(quizId);
