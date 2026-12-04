import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// El idioma de la app. Lo usa MaterialApp para los textos traducidos (la
/// trivia, RF-TRV-06) y [appLanguageProvider] para los datos de PokeAPI.
/// Empieza en español; se cambia desde la trivia.
class AppLocale extends Notifier<Locale> {
  @override
  Locale build() => const Locale('es');

  void set(Locale locale) => state = locale;
}

final appLocaleProvider = NotifierProvider<AppLocale, Locale>(AppLocale.new);

/// El código del idioma en que se muestran los textos de PokeAPI («es»,
/// «en»). Sale del idioma de la app: al cambiarlo, también cambian los
/// nombres de tipos, habilidades y movimientos.
final appLanguageProvider = Provider<String>((ref) {
  return ref.watch(appLocaleProvider).languageCode;
});
