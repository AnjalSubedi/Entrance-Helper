import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/question_model.dart';
import '../models/test_model.dart';
import '../repositories/exam_repository.dart';

// Exam Session State Definition
class ExamSessionState {
  final String sessionId;
  final List<QuestionModel> questions;
  final Map<String, int?> responses; // questionId -> selectedOption
  final Set<String> flagged; // set of flagged questionIds
  final int currentIndex;
  final DateTime endsAt;
  final Duration timeRemaining;
  final String status;
  final bool isSyncing;
  final String? errorMessage;

  ExamSessionState({
    required this.sessionId,
    required this.questions,
    required this.responses,
    required this.flagged,
    required this.currentIndex,
    required this.endsAt,
    required this.timeRemaining,
    required this.status,
    this.isSyncing = false,
    this.errorMessage,
  });

  ExamSessionState copyWith({
    String? sessionId,
    List<QuestionModel>? questions,
    Map<String, int?>? responses,
    Set<String>? flagged,
    int? currentIndex,
    DateTime? endsAt,
    Duration? timeRemaining,
    String? status,
    bool? isSyncing,
    String? errorMessage,
  }) {
    return ExamSessionState(
      sessionId: sessionId ?? this.sessionId,
      questions: questions ?? this.questions,
      responses: responses ?? this.responses,
      flagged: flagged ?? this.flagged,
      currentIndex: currentIndex ?? this.currentIndex,
      endsAt: endsAt ?? this.endsAt,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      status: status ?? this.status,
      isSyncing: isSyncing ?? this.isSyncing,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

// Repository Provider
final examRepositoryProvider = Provider<ExamRepository>((ref) {
  return ExamRepository();
});

class ExamSessionNotifier extends StateNotifier<ExamSessionState?> {
  final ExamRepository _repository;
  Timer? _countdownTimer;
  Timer? _debounceSyncTimer;
  Set<String> _unsyncedQuestionIds = {};

  ExamSessionNotifier(this._repository) : super(null);

  Future<void> startNewSession(String testId) async {
    state = null; // Reset
    try {
      final sessionData = await _repository.startSession(testId);
      final sessionId = sessionData['sessionId'] as String;
      final endsAt = DateTime.parse(sessionData['endsAt'] as String);
      
      var qList = sessionData['questions'] as List? ?? [];
      final questions = qList.map((i) => QuestionModel.fromJson(i)).toList();

      // Setup state
      state = ExamSessionState(
        sessionId: sessionId,
        questions: questions,
        responses: {},
        flagged: {},
        currentIndex: 0,
        endsAt: endsAt,
        timeRemaining: endsAt.difference(DateTime.now()),
        status: 'ACTIVE',
      );

      // Persist test structure locally in Hive for offline resilience
      final box = await Hive.openBox('entrance_nepal_exam_box');
      await box.put('current_session_id', sessionId);
      await box.put('ends_at', endsAt.toIso8601String());
      await box.put('questions', questions.map((q) => q.toJson()).toList());
      await box.put('responses', <String, int>{});
      await box.put('flagged', <String>[]);

      _startTimer();
    } catch (e) {
      state = ExamSessionState(
        sessionId: '',
        questions: [],
        responses: {},
        flagged: {},
        currentIndex: 0,
        endsAt: DateTime.now(),
        timeRemaining: Duration.zero,
        status: 'ERROR',
        errorMessage: e.toString(),
      );
    }
  }

  // Load existing session (e.g. on app restart) to survive crashes
  Future<bool> tryResumeActiveSession() async {
    final box = await Hive.openBox('entrance_nepal_exam_box');
    final sessionId = box.get('current_session_id') as String?;
    final endsAtStr = box.get('ends_at') as String?;

    if (sessionId != null && endsAtStr != null) {
      final endsAt = DateTime.parse(endsAtStr);
      if (endsAt.isAfter(DateTime.now())) {
        // Load questions
        var qRaw = box.get('questions') as List? ?? [];
        final List<QuestionModel> questions = qRaw.map((i) => QuestionModel.fromJson(Map<String, dynamic>.from(i))).toList();

        // Load responses
        var respRaw = box.get('responses') as Map? ?? {};
        final Map<String, int?> responses = Map<String, int?>.from(respRaw);

        // Load flagged
        var flagRaw = box.get('flagged') as List? ?? [];
        final Set<String> flagged = Set<String>.from(flagRaw);

        state = ExamSessionState(
          sessionId: sessionId,
          questions: questions,
          responses: responses,
          flagged: flagged,
          currentIndex: 0,
          endsAt: endsAt,
          timeRemaining: endsAt.difference(DateTime.now()),
          status: 'ACTIVE',
        );

        _startTimer();
        return true;
      }
    }
    return false;
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state == null) {
        timer.cancel();
        return;
      }
      final remaining = state!.endsAt.difference(DateTime.now());
      if (remaining.isNegative || remaining == Duration.zero) {
        timer.cancel();
        state = state!.copyWith(timeRemaining: Duration.zero, status: 'EXPIRED');
        submitExam(); // Auto-submit when timer expires
      } else {
        state = state!.copyWith(timeRemaining: remaining);
      }
    });
  }

  void selectOption(int optionIndex) {
    if (state == null || state!.status != 'ACTIVE') return;

    final currentQuestionId = state!.questions[state!.currentIndex].id;
    final updatedResponses = Map<String, int?>.from(state!.responses);
    updatedResponses[currentQuestionId] = optionIndex;

    state = state!.copyWith(responses: updatedResponses);

    // Save locally to Hive immediately
    _saveResponsesToHive(updatedResponses);

    // Track unsynced answer for debounced API backup
    _unsyncedQuestionIds.add(currentQuestionId);
    _triggerDebouncedSync();
  }

  void clearOption() {
    if (state == null || state!.status != 'ACTIVE') return;

    final currentQuestionId = state!.questions[state!.currentIndex].id;
    final updatedResponses = Map<String, int?>.from(state!.responses);
    updatedResponses.remove(currentQuestionId);

    state = state!.copyWith(responses: updatedResponses);

    // Save locally to Hive immediately
    _saveResponsesToHive(updatedResponses);

    // Sync removal
    _unsyncedQuestionIds.add(currentQuestionId);
    _triggerDebouncedSync();
  }

  void toggleFlag() {
    if (state == null || state!.status != 'ACTIVE') return;

    final currentQuestionId = state!.questions[state!.currentIndex].id;
    final updatedFlagged = Set<String>.from(state!.flagged);

    if (updatedFlagged.contains(currentQuestionId)) {
      updatedFlagged.remove(currentQuestionId);
    } else {
      updatedFlagged.add(currentQuestionId);
    }

    state = state!.copyWith(flagged: updatedFlagged);

    // Save locally to Hive
    _saveFlaggedToHive(updatedFlagged);
  }

  void goToQuestion(int index) {
    if (state == null || index < 0 || index >= state!.questions.length) return;
    state = state!.copyWith(currentIndex: index);
  }

  void nextQuestion() {
    if (state == null) return;
    goToQuestion(state!.currentIndex + 1);
  }

  void prevQuestion() {
    if (state == null) return;
    goToQuestion(state!.currentIndex - 1);
  }

  // Debounced API Syncer running 500ms after user pauses tapping options
  void _triggerDebouncedSync() {
    _debounceSyncTimer?.cancel();
    _debounceSyncTimer = Timer(const Duration(milliseconds: 500), () async {
      if (state == null || _unsyncedQuestionIds.isEmpty) return;

      final sessionId = state!.sessionId;
      final qIdsToSync = Set<String>.from(_unsyncedQuestionIds);
      _unsyncedQuestionIds.clear();

      state = state!.copyWith(isSyncing: true);

      try {
        for (const qId in qIdsToSync) {
          final selIndex = state!.responses[qId];
          await _repository.saveAnswer(sessionId, qId, selIndex);
        }
        state = state!.copyWith(isSyncing: false);
      } catch (e) {
        // Failed syncing due to poor network. Restore unsynced references so we attempt next time.
        _unsyncedQuestionIds.addAll(qIdsToSync);
        state = state!.copyWith(isSyncing: false);
      }
    });
  }

  Future<Map<String, dynamic>?> submitExam() async {
    if (state == null) return null;
    _countdownTimer?.cancel();
    _debounceSyncTimer?.cancel();

    final sessionId = state!.sessionId;
    state = state!.copyWith(status: 'SUBMITTING');

    try {
      // Force sync any remaining unsynced selections first
      for (const qId in _unsyncedQuestionIds) {
        final selIndex = state!.responses[qId];
        await _repository.saveAnswer(sessionId, qId, selIndex);
      }
      _unsyncedQuestionIds.clear();

      // Submit
      final result = await _repository.submitSession(sessionId);
      
      // Wipe local Hive active boxes on successful submit
      final box = await Hive.openBox('entrance_nepal_exam_box');
      await box.delete('current_session_id');
      await box.delete('ends_at');
      await box.delete('questions');
      await box.delete('responses');
      await box.delete('flagged');

      state = null; // Clear state
      return result;
    } catch (e) {
      state = state!.copyWith(status: 'ACTIVE', errorMessage: e.toString());
      return null;
    }
  }

  // Hive writing utilities
  void _saveResponsesToHive(Map<String, int?> data) async {
    final box = await Hive.openBox('entrance_nepal_exam_box');
    await box.put('responses', data);
  }

  void _saveFlaggedToHive(Set<String> data) async {
    final box = await Hive.openBox('entrance_nepal_exam_box');
    await box.put('flagged', data.toList());
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _debounceSyncTimer?.cancel();
    super.dispose();
  }
}

final examSessionProvider = StateNotifierProvider<ExamSessionNotifier, ExamSessionState?>((ref) {
  final repository = ref.watch(examRepositoryProvider);
  return ExamSessionNotifier(repository);
});
