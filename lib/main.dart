import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/pokemon/presentation/providers/pokemon_filters_provider.dart';
import 'features/pokemon/presentation/providers/pokemon_list_provider.dart';
import 'features/pokemon/presentation/providers/search_text_provider.dart';

Future<void> main() async {
  // Hace falta para abrir la base de datos antes de runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Sin los reintentos automáticos de Riverpod 3. La app decide los suyos
  // (el monitor cada 30 s, el sync con su política), y los errores de red no
  // llegan a los providers: el repositorio los atrapa y lee la base. Lo único
  // que llega como error es una falla de la base, y reintentarla no sirve:
  // la pantalla debe mostrar el error y «Reintentar» enseguida.
  final container = ProviderContainer(retry: (retryCount, error) => null);

  // Lo guardado se pone antes de mostrar la app, así la lista abre
  // directamente con la búsqueda, los filtros y el orden (RF-FIL-04).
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
