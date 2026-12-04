import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/app_language_provider.dart';
import '../features/pokemon/presentation/providers/catalog_sync_policy_provider.dart';
import '../l10n/app_localizations.dart';
import 'home_page.dart';
import 'theme.dart';

class PokedexApp extends ConsumerWidget {
  const PokedexApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mantiene activa la política de sincronización mientras la app exista.
    ref.watch(catalogSyncPolicyProvider);

    return MaterialApp(
      title: 'Pokédex',
      theme: buildAppTheme(),
      // Idioma elegido en la app; los textos traducidos salen de lib/l10n.
      locale: ref.watch(appLocaleProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}
