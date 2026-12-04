/// Una partida terminada (RF-TRV-03).
class TriviaRecord {
  const TriviaRecord({
    required this.score,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.playedAt,
  });

  final int score;
  final int correctAnswers;
  final int totalQuestions;
  final DateTime playedAt;
}

/// Una respuesta de la partida: qué Pokémon era y si se acertó.
class TriviaAnswer {
  const TriviaAnswer({required this.pokemonId, required this.correct});

  final int pokemonId;
  final bool correct;
}
