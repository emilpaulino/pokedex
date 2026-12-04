import 'dart:math';

import '../entities/achievement.dart';
import '../entities/trivia_question.dart';
import '../entities/trivia_record.dart';

/// Las reglas de la trivia (RF-TRV-02, 04 y 05). Todos los valores están
/// aquí y el README los documenta.
abstract final class TriviaRules {
  static const questionsPerGame = 10;
  static const optionsPerQuestion = 4;
  static const secondsPerQuestion = 15;

  /// Cada acierto vale [pointsPerCorrect] más [pointsPerSecondLeft] por cada
  /// segundo que sobre. Máximo por partida: 10 × (100 + 10 × 15) = 2500.
  static const pointsPerCorrect = 100;
  static const pointsPerSecondLeft = 10;

  /// Umbral offline (RF-TRV-05): sin Internet hacen falta al menos estos
  /// Pokémon con la imagen guardada, uno por pregunta.
  static const minPokemonOffline = questionsPerGame;

  // Umbrales de los logros (RF-TRV-04).
  static const sharpEyeCorrect = 7;
  static const lightningScore = 2000;
  static const regularGames = 5;
}

/// Los puntos de una respuesta: 0 si es incorrecta o se acabó el tiempo.
int scoreFor({required bool correct, required int secondsLeft}) {
  if (!correct) return 0;
  return TriviaRules.pointsPerCorrect +
      TriviaRules.pointsPerSecondLeft * secondsLeft;
}

/// Arma las preguntas: una por cada Pokémon de [pool].answers, con su nombre
/// y tres nombres distintos al azar, mezclados.
List<TriviaQuestion> buildQuestions(TriviaPool pool, Random random) {
  final questions = <TriviaQuestion>[];

  for (final pokemon in pool.answers.take(TriviaRules.questionsPerGame)) {
    final wrong = {
      for (final name in pool.names)
        if (name != pokemon.displayName) name,
    }.toList()..shuffle(random);

    final options = [
      pokemon.displayName,
      ...wrong.take(TriviaRules.optionsPerQuestion - 1),
    ]..shuffle(random);

    questions.add(TriviaQuestion(pokemon: pokemon, options: options));
  }

  return questions;
}

/// Los logros que cumple esta partida. Los que ya estaban desbloqueados se
/// restan después.
Set<Achievement> earnedAchievements({
  required TriviaRecord record,
  required int gamesPlayed,
}) {
  return {
    Achievement.firstGame,
    if (record.correctAnswers >= TriviaRules.sharpEyeCorrect)
      Achievement.sharpEye,
    if (record.correctAnswers == record.totalQuestions) Achievement.master,
    if (record.score >= TriviaRules.lightningScore) Achievement.lightning,
    if (gamesPlayed >= TriviaRules.regularGames) Achievement.regular,
  };
}
