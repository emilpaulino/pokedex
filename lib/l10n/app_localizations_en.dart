// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get triviaTitle => 'Trivia';

  @override
  String get triviaQuestion => 'Who\'s that Pokémon?';

  @override
  String get triviaPlay => 'Play';

  @override
  String triviaRules(int questions, int options, int seconds) {
    return '$questions questions with $options options and $seconds seconds each. Each correct answer is worth 100 points plus 10 for every second left.';
  }

  @override
  String get triviaRanking => 'Top games';

  @override
  String get triviaNoGames => 'You haven\'t played any games yet.';

  @override
  String get triviaAchievements => 'Achievements';

  @override
  String get triviaLoading => 'Preparing the game…';

  @override
  String triviaNotEnoughData(int minimum, int available) {
    return 'To play offline you need at least $minimum Pokémon with a saved image and you have $available. Connect to the Internet or open more Pokémon in the Pokédex.';
  }

  @override
  String get triviaError => 'The game couldn\'t be prepared.';

  @override
  String get triviaRetry => 'Retry';

  @override
  String triviaQuestionCount(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String triviaScore(int score) {
    return '$score points';
  }

  @override
  String triviaSecondsLeft(int seconds) {
    return '$seconds s';
  }

  @override
  String triviaCorrect(String name) {
    return 'Correct! It\'s $name.';
  }

  @override
  String triviaWrong(String name) {
    return 'Wrong. It was $name.';
  }

  @override
  String triviaTimeUp(String name) {
    return 'Time\'s up! It was $name.';
  }

  @override
  String get triviaNext => 'Next';

  @override
  String get triviaSeeResult => 'See result';

  @override
  String get triviaFinished => 'Game over';

  @override
  String triviaResultSummary(int correct, int total) {
    return '$correct of $total correct';
  }

  @override
  String get triviaNewAchievements => 'Achievements unlocked!';

  @override
  String get triviaPlayAgain => 'Play again';

  @override
  String get triviaBack => 'Back';

  @override
  String get triviaLanguage => 'Language';

  @override
  String get achFirstGameTitle => 'First game';

  @override
  String get achFirstGameDescription => 'Finish a game.';

  @override
  String get achSharpEyeTitle => 'Sharp eye';

  @override
  String achSharpEyeDescription(int count) {
    return 'Get $count or more right in one game.';
  }

  @override
  String get achMasterTitle => 'Pokémon Master';

  @override
  String achMasterDescription(int count) {
    return 'Get all $count questions right in one game.';
  }

  @override
  String get achLightningTitle => 'Lightning';

  @override
  String achLightningDescription(int points) {
    return 'Score $points points or more in one game.';
  }

  @override
  String get achRegularTitle => 'Regular';

  @override
  String achRegularDescription(int count) {
    return 'Play $count games.';
  }
}
