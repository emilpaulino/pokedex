import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @triviaTitle.
  ///
  /// In es, this message translates to:
  /// **'Trivia'**
  String get triviaTitle;

  /// No description provided for @triviaQuestion.
  ///
  /// In es, this message translates to:
  /// **'¿Quién es este Pokémon?'**
  String get triviaQuestion;

  /// No description provided for @triviaPlay.
  ///
  /// In es, this message translates to:
  /// **'Jugar'**
  String get triviaPlay;

  /// No description provided for @triviaRules.
  ///
  /// In es, this message translates to:
  /// **'{questions} preguntas con {options} opciones y {seconds} segundos cada una. Cada acierto vale 100 puntos más 10 por cada segundo que sobre.'**
  String triviaRules(int questions, int options, int seconds);

  /// No description provided for @triviaRanking.
  ///
  /// In es, this message translates to:
  /// **'Mejores partidas'**
  String get triviaRanking;

  /// No description provided for @triviaNoGames.
  ///
  /// In es, this message translates to:
  /// **'Todavía no has jugado ninguna partida.'**
  String get triviaNoGames;

  /// No description provided for @triviaAchievements.
  ///
  /// In es, this message translates to:
  /// **'Logros'**
  String get triviaAchievements;

  /// No description provided for @triviaLoading.
  ///
  /// In es, this message translates to:
  /// **'Preparando la partida…'**
  String get triviaLoading;

  /// No description provided for @triviaNotEnoughData.
  ///
  /// In es, this message translates to:
  /// **'Para jugar sin Internet hacen falta al menos {minimum} Pokémon con la imagen guardada y tienes {available}. Conéctate a Internet o abre más Pokémon en la Pokédex.'**
  String triviaNotEnoughData(int minimum, int available);

  /// No description provided for @triviaError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo preparar la partida.'**
  String get triviaError;

  /// No description provided for @triviaRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get triviaRetry;

  /// No description provided for @triviaQuestionCount.
  ///
  /// In es, this message translates to:
  /// **'Pregunta {current} de {total}'**
  String triviaQuestionCount(int current, int total);

  /// No description provided for @triviaScore.
  ///
  /// In es, this message translates to:
  /// **'{score} puntos'**
  String triviaScore(int score);

  /// No description provided for @triviaSecondsLeft.
  ///
  /// In es, this message translates to:
  /// **'{seconds} s'**
  String triviaSecondsLeft(int seconds);

  /// No description provided for @triviaCorrect.
  ///
  /// In es, this message translates to:
  /// **'¡Correcto! Es {name}.'**
  String triviaCorrect(String name);

  /// No description provided for @triviaWrong.
  ///
  /// In es, this message translates to:
  /// **'Incorrecto. Era {name}.'**
  String triviaWrong(String name);

  /// No description provided for @triviaTimeUp.
  ///
  /// In es, this message translates to:
  /// **'¡Se acabó el tiempo! Era {name}.'**
  String triviaTimeUp(String name);

  /// No description provided for @triviaNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get triviaNext;

  /// No description provided for @triviaSeeResult.
  ///
  /// In es, this message translates to:
  /// **'Ver resultado'**
  String get triviaSeeResult;

  /// No description provided for @triviaFinished.
  ///
  /// In es, this message translates to:
  /// **'Partida terminada'**
  String get triviaFinished;

  /// No description provided for @triviaResultSummary.
  ///
  /// In es, this message translates to:
  /// **'{correct} de {total} aciertos'**
  String triviaResultSummary(int correct, int total);

  /// No description provided for @triviaNewAchievements.
  ///
  /// In es, this message translates to:
  /// **'¡Logros desbloqueados!'**
  String get triviaNewAchievements;

  /// No description provided for @triviaPlayAgain.
  ///
  /// In es, this message translates to:
  /// **'Jugar otra vez'**
  String get triviaPlayAgain;

  /// No description provided for @triviaBack.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get triviaBack;

  /// No description provided for @triviaLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get triviaLanguage;

  /// No description provided for @achFirstGameTitle.
  ///
  /// In es, this message translates to:
  /// **'Primera partida'**
  String get achFirstGameTitle;

  /// No description provided for @achFirstGameDescription.
  ///
  /// In es, this message translates to:
  /// **'Termina una partida.'**
  String get achFirstGameDescription;

  /// No description provided for @achSharpEyeTitle.
  ///
  /// In es, this message translates to:
  /// **'Buen ojo'**
  String get achSharpEyeTitle;

  /// No description provided for @achSharpEyeDescription.
  ///
  /// In es, this message translates to:
  /// **'Acierta {count} o más en una partida.'**
  String achSharpEyeDescription(int count);

  /// No description provided for @achMasterTitle.
  ///
  /// In es, this message translates to:
  /// **'Maestro Pokémon'**
  String get achMasterTitle;

  /// No description provided for @achMasterDescription.
  ///
  /// In es, this message translates to:
  /// **'Acierta las {count} preguntas de una partida.'**
  String achMasterDescription(int count);

  /// No description provided for @achLightningTitle.
  ///
  /// In es, this message translates to:
  /// **'Rayo'**
  String get achLightningTitle;

  /// No description provided for @achLightningDescription.
  ///
  /// In es, this message translates to:
  /// **'Consigue {points} puntos o más en una partida.'**
  String achLightningDescription(int points);

  /// No description provided for @achRegularTitle.
  ///
  /// In es, this message translates to:
  /// **'Constante'**
  String get achRegularTitle;

  /// No description provided for @achRegularDescription.
  ///
  /// In es, this message translates to:
  /// **'Juega {count} partidas.'**
  String achRegularDescription(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
