// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get triviaTitle => 'Trivia';

  @override
  String get triviaQuestion => '¿Quién es este Pokémon?';

  @override
  String get triviaPlay => 'Jugar';

  @override
  String triviaRules(int questions, int options, int seconds) {
    return '$questions preguntas con $options opciones y $seconds segundos cada una. Cada acierto vale 100 puntos más 10 por cada segundo que sobre.';
  }

  @override
  String get triviaRanking => 'Mejores partidas';

  @override
  String get triviaNoGames => 'Todavía no has jugado ninguna partida.';

  @override
  String get triviaAchievements => 'Logros';

  @override
  String get triviaLoading => 'Preparando la partida…';

  @override
  String triviaNotEnoughData(int minimum, int available) {
    return 'Para jugar sin Internet hacen falta al menos $minimum Pokémon con la imagen guardada y tienes $available. Conéctate a Internet o abre más Pokémon en la Pokédex.';
  }

  @override
  String get triviaError => 'No se pudo preparar la partida.';

  @override
  String get triviaRetry => 'Reintentar';

  @override
  String triviaQuestionCount(int current, int total) {
    return 'Pregunta $current de $total';
  }

  @override
  String triviaScore(int score) {
    return '$score puntos';
  }

  @override
  String triviaSecondsLeft(int seconds) {
    return '$seconds s';
  }

  @override
  String triviaCorrect(String name) {
    return '¡Correcto! Es $name.';
  }

  @override
  String triviaWrong(String name) {
    return 'Incorrecto. Era $name.';
  }

  @override
  String triviaTimeUp(String name) {
    return '¡Se acabó el tiempo! Era $name.';
  }

  @override
  String get triviaNext => 'Siguiente';

  @override
  String get triviaSeeResult => 'Ver resultado';

  @override
  String get triviaFinished => 'Partida terminada';

  @override
  String triviaResultSummary(int correct, int total) {
    return '$correct de $total aciertos';
  }

  @override
  String get triviaNewAchievements => '¡Logros desbloqueados!';

  @override
  String get triviaPlayAgain => 'Jugar otra vez';

  @override
  String get triviaBack => 'Volver';

  @override
  String get triviaLanguage => 'Idioma';

  @override
  String get achFirstGameTitle => 'Primera partida';

  @override
  String get achFirstGameDescription => 'Termina una partida.';

  @override
  String get achSharpEyeTitle => 'Buen ojo';

  @override
  String achSharpEyeDescription(int count) {
    return 'Acierta $count o más en una partida.';
  }

  @override
  String get achMasterTitle => 'Maestro Pokémon';

  @override
  String achMasterDescription(int count) {
    return 'Acierta las $count preguntas de una partida.';
  }

  @override
  String get achLightningTitle => 'Rayo';

  @override
  String achLightningDescription(int points) {
    return 'Consigue $points puntos o más en una partida.';
  }

  @override
  String get achRegularTitle => 'Constante';

  @override
  String achRegularDescription(int count) {
    return 'Juega $count partidas.';
  }
}
