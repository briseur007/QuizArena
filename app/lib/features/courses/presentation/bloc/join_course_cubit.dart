import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';

sealed class JoinCourseState extends Equatable {
  const JoinCourseState();

  @override
  List<Object?> get props => [];
}

final class JoinInProgress extends JoinCourseState {
  const JoinInProgress();
}

/// Inscrit au cours (ou déjà inscrit) : on ouvre ses quiz.
final class JoinSucceeded extends JoinCourseState {
  const JoinSucceeded({required this.courseId, this.course, this.alreadyMember = false});
  final String courseId;

  /// Pour l'en-tête de la page du cours (absent si introuvable).
  final Course? course;
  final bool alreadyMember;

  String get message =>
      alreadyMember ? 'Tu es déjà inscrit à ce cours.' : 'Tu as rejoint « ${course?.name ?? 'le cours'} ».';

  @override
  List<Object?> get props => [courseId, course, alreadyMember];
}

/// Le lien sert aux étudiants : un enseignant ne rejoint pas de cours.
final class JoinNotStudent extends JoinCourseState {
  const JoinNotStudent();
}

final class JoinFailed extends JoinCourseState {
  const JoinFailed(this.message, {this.canRetry = true});
  final String message;
  final bool canRetry;

  @override
  List<Object?> get props => [message, canRetry];
}

/// Écran ouvert par un lien d'invitation `/join/<code>`.
class JoinCourseCubit extends Cubit<JoinCourseState> {
  JoinCourseCubit(this._repository) : super(const JoinInProgress());

  final CourseRepository _repository;

  Future<void> join(String code, {required bool isTeacher}) async {
    if (isTeacher) {
      emit(const JoinNotStudent());
      return;
    }
    emit(const JoinInProgress());
    final result = await _repository.joinCourse(code);
    switch (result) {
      case Ok(:final value):
        emit(JoinSucceeded(courseId: value.id, course: value));
      case Err(failure: ConflictFailure(code: 'ALREADY_ENROLLED', :final details)) when details['courseId'] is String:
        final courseId = details['courseId'] as String;
        emit(JoinSucceeded(courseId: courseId, course: await _findCourse(courseId), alreadyMember: true));
      case Err(failure: NotFoundFailure()):
        emit(
          const JoinFailed(
            'Ce lien n’est plus valide : l’enseignant a peut-être changé le code. '
            'Demande-lui un nouveau lien ou le code du cours.',
            canRetry: false,
          ),
        );
      case Err(:final failure):
        emit(JoinFailed(failure.message));
    }
  }

  Future<Course?> _findCourse(String courseId) async {
    final result = await _repository.fetchCourses();
    return switch (result) {
      Ok(:final value) => value.where((c) => c.id == courseId).firstOrNull,
      Err() => null,
    };
  }
}
