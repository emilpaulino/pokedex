/// Los logros de la trivia (RF-TRV-04). Los umbrales de cada uno están en
/// TriviaRules, en un solo lugar, y el README los documenta.
enum Achievement {
  /// Terminar una partida.
  firstGame('first_game'),

  /// Acertar TriviaRules.sharpEyeCorrect o más en una partida.
  sharpEye('sharp_eye'),

  /// Acertar todas las preguntas de una partida.
  master('pokemon_master'),

  /// Conseguir TriviaRules.lightningScore puntos o más en una partida.
  lightning('lightning'),

  /// Jugar TriviaRules.regularGames partidas.
  regular('regular');

  const Achievement(this.id);

  /// La clave que se guarda en la tabla Achievements.
  final String id;

  static Achievement? fromId(String id) =>
      values.where((a) => a.id == id).firstOrNull;
}
