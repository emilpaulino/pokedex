import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/achievement.dart';
import '../../domain/entities/trivia_question.dart';
import '../../domain/entities/trivia_record.dart';
import '../../domain/usecases/trivia_rules.dart';
import 'trivia_providers.dart';

enum TriviaStatus { loading, notEnoughData, error, playing, finished }

/// El estado de una partida.
class TriviaGameState {
  const TriviaGameState({
    this.status = TriviaStatus.loading,
    this.questions = const [],
    this.index = 0,
    this.score = 0,
    this.correctAnswers = 0,
    this.secondsLeft = TriviaRules.secondsPerQuestion,
    this.answered = false,
    this.selected,
    this.availablePokemon = 0,
    this.newAchievements = const {},
  });

  final TriviaStatus status;
  final List<TriviaQuestion> questions;
  final int index;
  final int score;
  final int correctAnswers;
  final int secondsLeft;

  /// Si la pregunta actual ya se respondió (o se acabó el tiempo).
  final bool answered;

  /// La opción elegida. Null con la pregunta respondida: se acabó el tiempo.
  final String? selected;

  /// Cuántos Pokémon con imagen hay (para el mensaje de datos insuficientes).
  final int availablePokemon;

  /// Los logros que se desbloquearon al terminar.
  final Set<Achievement> newAchievements;

  TriviaQuestion get question => questions[index];
  bool get isLastQuestion => index == questions.length - 1;
  bool get timedOut => answered && selected == null;

  TriviaGameState copyWith({
    TriviaStatus? status,
    int? index,
    int? score,
    int? correctAnswers,
    int? secondsLeft,
    bool? answered,
    String? selected,
    bool clearSelected = false,
    Set<Achievement>? newAchievements,
  }) {
    return TriviaGameState(
      status: status ?? this.status,
      questions: questions,
      index: index ?? this.index,
      score: score ?? this.score,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      answered: answered ?? this.answered,
      selected: clearSelected ? null : (selected ?? this.selected),
      availablePokemon: availablePokemon,
      newAchievements: newAchievements ?? this.newAchievements,
    );
  }
}

/// Lleva una partida: prepara las preguntas, cuenta el tiempo, suma los
/// puntos y al final guarda la partida y los logros.
class TriviaGameController extends Notifier<TriviaGameState> {
  final _random = Random();
  final _answers = <TriviaAnswer>[];
  Timer? _timer;

  @override
  TriviaGameState build() {
    // autoDispose: al salir de la pantalla se cancela la partida y el reloj.
    ref.onDispose(() => _timer?.cancel());
    Future.microtask(start);
    return const TriviaGameState();
  }

  /// Prepara una partida nueva.
  Future<void> start() async {
    _timer?.cancel();
    _answers.clear();
    state = const TriviaGameState();

    try {
      final pool = await ref
          .read(triviaRepositoryProvider)
          .getPool(count: TriviaRules.questionsPerGame);
      if (!ref.mounted) return;

      final distinctNames = pool.names.toSet().length;
      if (pool.answers.length < TriviaRules.minPokemonOffline ||
          distinctNames < TriviaRules.optionsPerQuestion) {
        state = TriviaGameState(
          status: TriviaStatus.notEnoughData,
          availablePokemon: pool.answers.length,
        );
        return;
      }

      state = TriviaGameState(
        status: TriviaStatus.playing,
        questions: buildQuestions(pool, _random),
      );
      _startTimer();
    } catch (error) {
      debugPrint('[Trivia] No se pudo preparar la partida: $error');
      if (ref.mounted) {
        state = const TriviaGameState(status: TriviaStatus.error);
      }
    }
  }

  void answer(String option) {
    if (state.status != TriviaStatus.playing || state.answered) return;
    _timer?.cancel();

    final correct = option == state.question.pokemon.displayName;
    _record(correct);
    state = state.copyWith(
      answered: true,
      selected: option,
      score:
          state.score +
          scoreFor(correct: correct, secondsLeft: state.secondsLeft),
      correctAnswers: state.correctAnswers + (correct ? 1 : 0),
    );
  }

  void next() {
    if (!state.answered) return;
    if (state.isLastQuestion) {
      _finish();
      return;
    }
    state = state.copyWith(
      index: state.index + 1,
      answered: false,
      clearSelected: true,
      secondsLeft: TriviaRules.secondsPerQuestion,
    );
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!ref.mounted) return;
    final left = state.secondsLeft - 1;
    if (left > 0) {
      state = state.copyWith(secondsLeft: left);
      return;
    }
    // Se acabó el tiempo: cuenta como fallo.
    _timer?.cancel();
    _record(false);
    state = state.copyWith(secondsLeft: 0, answered: true, clearSelected: true);
  }

  void _record(bool correct) {
    _answers.add(
      TriviaAnswer(pokemonId: state.question.pokemon.id, correct: correct),
    );
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final record = TriviaRecord(
      score: state.score,
      correctAnswers: state.correctAnswers,
      totalQuestions: state.questions.length,
      playedAt: DateTime.now(),
    );
    final repository = ref.read(triviaRepositoryProvider);

    var newAchievements = <Achievement>{};
    try {
      await repository.saveGame(record, List.of(_answers));
      final gamesPlayed = await repository.countGames();
      final unlocked = await repository.getUnlockedAchievements();
      newAchievements = earnedAchievements(
        record: record,
        gamesPlayed: gamesPlayed,
      ).difference(unlocked);
      await repository.unlockAchievements(newAchievements, record.playedAt);
      debugPrint(
        '[Trivia] Partida guardada: ${record.score} puntos, '
        '${record.correctAnswers}/${record.totalQuestions}. Logros nuevos: '
        '${newAchievements.map((a) => a.id).join(', ')}',
      );
    } catch (error) {
      debugPrint('[Trivia] No se pudo guardar la partida: $error');
    }

    if (!ref.mounted) return;
    // La pantalla de inicio de la trivia vuelve a leer el ranking y los logros.
    ref.invalidate(triviaRankingProvider);
    ref.invalidate(unlockedAchievementsProvider);
    state = state.copyWith(
      status: TriviaStatus.finished,
      newAchievements: newAchievements,
    );
  }
}

final triviaGameControllerProvider =
    NotifierProvider.autoDispose<TriviaGameController, TriviaGameState>(
      TriviaGameController.new,
    );
