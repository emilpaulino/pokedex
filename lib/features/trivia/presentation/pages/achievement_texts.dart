import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/achievement.dart';
import '../../domain/usecases/trivia_rules.dart';

/// El título y la descripción de un logro en el idioma de la app. Los
/// umbrales salen de TriviaRules, así el texto nunca dice otro número.
(String, String) achievementTexts(AppLocalizations l10n, Achievement a) {
  return switch (a) {
    Achievement.firstGame => (
      l10n.achFirstGameTitle,
      l10n.achFirstGameDescription,
    ),
    Achievement.sharpEye => (
      l10n.achSharpEyeTitle,
      l10n.achSharpEyeDescription(TriviaRules.sharpEyeCorrect),
    ),
    Achievement.master => (
      l10n.achMasterTitle,
      l10n.achMasterDescription(TriviaRules.questionsPerGame),
    ),
    Achievement.lightning => (
      l10n.achLightningTitle,
      l10n.achLightningDescription(TriviaRules.lightningScore),
    ),
    Achievement.regular => (
      l10n.achRegularTitle,
      l10n.achRegularDescription(TriviaRules.regularGames),
    ),
  };
}
