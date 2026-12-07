import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/pokemon/presentation/providers/pokemon_filters_provider.dart';
import 'features/pokemon/presentation/providers/pokemon_list_provider.dart';
import 'features/pokemon/presentation/providers/search_text_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer(retry: (retryCount, error) => null);
  final saved = await container.read(pokemonRepositoryProvider).getSavedQuery();
  container.read(searchTextProvider.notifier).restore(saved.text);
  container.read(pokemonFiltersProvider.notifier).restore(saved);
  debugPrint(
    '[Filtros] Restaurado: texto "${saved.text}", tipo: ${saved.typeId}, '
    'generación: ${saved.generationId}, orden: ${saved.sort.name}',
  );

  runApp(
    UncontrolledProviderScope(container: container, child: const PokedexApp()),
  );
}
