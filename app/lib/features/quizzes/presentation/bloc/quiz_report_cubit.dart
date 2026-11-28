import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/result.dart';
import '../../../../core/live/coalescing_refresher.dart';
import '../../../../core/live/live_updates.dart';
import '../../domain/entities/quiz_report.dart';
import '../../domain/repositories/quiz_repository.dart';

enum ReportStatus { loading, success, failure }

final class QuizReportState extends Equatable {
  const QuizReportState({this.status = ReportStatus.loading, this.report, this.message, this.live = false});

  final ReportStatus status;
  final QuizReport? report;
  final String? message;

  /// Connecté au flux temps réel : les remises s'affichent sans rafraîchir.
  final bool live;

  QuizReportState copyWith({ReportStatus? status, QuizReport? report, String? message, bool? live}) => QuizReportState(
    status: status ?? this.status,
    report: report ?? this.report,
    message: message ?? this.message,
    live: live ?? this.live,
  );

  @override
  List<Object?> get props => [status, report, message, live];
}

/// Écran 08 · Rapport du quiz (enseignant), mis à jour en direct.
class QuizReportCubit extends Cubit<QuizReportState> {
  QuizReportCubit(this._repository, this._live) : super(const QuizReportState()) {
    _refresher = CoalescingRefresher(_refreshSilently);
  }

  final QuizRepository _repository;
  final LiveUpdates _live;
  late final CoalescingRefresher _refresher;
  StreamSubscription<LiveEvent>? _subscription;
  String? _quizId;
  bool _connectedBefore = false;

  Future<void> load(String quizId) async {
    _quizId = quizId;
    emit(QuizReportState(live: state.live));
    final result = await _repository.report(quizId);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => QuizReportState(status: ReportStatus.success, report: value, live: state.live),
      Err(:final failure) => QuizReportState(status: ReportStatus.failure, message: failure.message, live: state.live),
    });
    _subscription ??= _live.quizEvents(quizId).listen(_onLiveEvent);
  }

  void _onLiveEvent(LiveEvent event) {
    switch (event.type) {
      case LiveEventType.ready:
        emit(state.copyWith(live: true));
        // Après une coupure, des copies ont pu être remises entre-temps.
        if (_connectedBefore) _refresher.request();
        _connectedBefore = true;
      case LiveEventType.disconnected:
        emit(state.copyWith(live: false));
      case _ when event.changesData:
        _refresher.request();
      case _:
        break;
    }
  }

  /// Recharge sans écran de chargement ; en cas d'échec, on garde l'affichage.
  Future<void> _refreshSilently() async {
    final quizId = _quizId;
    if (quizId == null || state.status != ReportStatus.success) return;
    final result = await _repository.report(quizId);
    if (isClosed) return;
    if (result case Ok(:final value)) emit(state.copyWith(report: value));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
