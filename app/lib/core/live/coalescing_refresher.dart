/// Recharge à la demande sans jamais lancer deux rechargements en parallèle.
///
/// Si 30 étudiants remettent leur copie dans la même seconde, l'écran reçoit
/// 30 événements : on fait un rechargement, puis un seul de plus pour tout ce
/// qui est arrivé entre-temps (au lieu de 30 requêtes).
class CoalescingRefresher {
  CoalescingRefresher(this._refresh);

  final Future<void> Function() _refresh;
  bool _running = false;
  bool _pending = false;

  Future<void> request() async {
    if (_running) {
      _pending = true;
      return;
    }
    _running = true;
    try {
      do {
        _pending = false;
        await _refresh();
      } while (_pending);
    } finally {
      _running = false;
    }
  }
}
