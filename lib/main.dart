import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/pokemon/presentation/providers/pokemon_filters_provider.dart';
import 'features/pokemon/presentation/providers/pokemon_list_provider.dart';
import 'features/pokemon/presentation/providers/search_text_provider.dart';

Future<void> main() async {
  // Hace falta para abrir la base de datos antes de runApp.
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();

  // Lo guardado se pone antes de mostrar la app, así la lista abre
  // directamente con la búsqueda, los filtros y el orden (RF-FIL-04).
  final saved = await container
      .read(pokemonRepositoryProvider)
      .getSavedQuery();
  container.read(searchTextProvider.notifier).restore(saved.text);
  container.read(pokemonFiltersProvider.notifier).restore(saved);
  debugPrint(
    '[Filtros] Restaurado: texto "${saved.text}", tipo: ${saved.typeId}, '
        'generación: ${saved.generationId}, orden: ${saved.sort.name}',
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const PokedexApp(),
    ),
  );
}