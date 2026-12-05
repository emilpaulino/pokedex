import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../app/widgets/connection_indicator.dart';
import '../../domain/entities/pokemon.dart';
import '../providers/catalog_sync_provider.dart';
import '../providers/pokemon_filters_provider.dart';
import '../providers/pokemon_list_controller.dart';
import '../providers/pokemon_list_provider.dart';
import '../providers/search_text_provider.dart';
import '../widgets/pokemon_card.dart';
import '../widgets/pokemon_filters_sheet.dart';
import 'pokemon_detail_page.dart';

import 'dart:math' as math;

class PokemonListPage extends ConsumerWidget {
  const PokemonListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(pokemonListControllerProvider);
    final sync = ref.watch(catalogSyncProvider);
    final searchText = ref.watch(searchTextProvider);
    final filters = ref.watch(pokemonFiltersProvider);

    // Si nunca terminó un sync completo, lo guardado es solo una parte
    // del catálogo (RF-FIL-05).
    final lastSync = ref.watch(lastSyncProvider);
    final catalogIncomplete = lastSync.hasValue && lastSync.value == null;

    // Recarga la lista desde el principio y sincroniza el catálogo.
    Future<void> refresh() {
      ref.read(catalogSyncProvider.notifier).refresh();
      return ref.refresh(pokemonListControllerProvider.future);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pokédex',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ConnectionIndicator(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Barra de búsqueda y botón de filtros
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: searchText,
                    onChanged: (text) =>
                        ref.read(searchTextProvider.notifier).onChanged(text),
                    decoration: InputDecoration(
                      hintText: 'Buscar Pokémon',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      filled: true,
                      fillColor: searchFieldColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Filtros y orden',
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.8,
                    ),
                    builder: (_) => const PokemonFiltersSheet(),
                  ),
                  icon: Badge(
                    isLabelVisible: filters.isActive,
                    child: const Icon(Icons.tune),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: list.when(
                // Mientras recarga, se sigue viendo la lista anterior.
                skipLoadingOnReload: true,
                data: (state) {
                  // Si hay Pokémon: se muestra la lista.
                  if (state.pokemons.isNotEmpty) {
                    final pokemonList = _PokemonList(
                      pokemons: state.pokemons,
                      hasMore: state.hasMore,
                      onLoadMore: () => ref
                          .read(pokemonListControllerProvider.notifier)
                          .loadMore(),
                      onRefresh: refresh,
                    );

                    // El aviso solo importa si los datos vienen de la base.
                    if (!catalogIncomplete || state.fromApi) {
                      return pokemonList;
                    }

                    return Column(
                      children: [
                        const _IncompleteCatalogBanner(),
                        const SizedBox(height: 12),
                        Expanded(child: pokemonList),
                      ],
                    );
                  }

                  // Si hay búsqueda o filtros y ningún Pokémon coincide.
                  if (searchText.isNotEmpty || filters.hasFilter) {
                    return const _MessageState(
                      icon: Icons.search_off,
                      message:
                          'No se encontró ningún Pokémon.\n'
                          'Prueba con otro nombre, número o filtro.',
                    );
                  }

                  // Si no hay Pokémon y se están descargando.
                  if (sync.isSyncing) {
                    return const _LoadingState(
                      message: 'Descargando la Pokédex…',
                    );
                  }

                  // Si no hay Pokémon: error o vacío.
                  final failure = state.failure ?? sync.failure;
                  return _MessageState(
                    icon: failure == null
                        ? Icons.catching_pokemon
                        : Icons.cloud_off,
                    message:
                        failure?.message ??
                        'Aún no hay Pokémon guardados. '
                            'Conéctate a Internet y toca Reintentar.',
                    onRetry: refresh,
                  );
                },
                loading: () => const _LoadingState(message: 'Cargando…'),
                error: (error, stackTrace) => _MessageState(
                  icon: Icons.error_outline,
                  message: 'No se pudieron leer los Pokémon guardados.',
                  onRetry: refresh,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aviso de que sin Internet solo se ve una parte del catálogo.
class _IncompleteCatalogBanner extends StatelessWidget {
  const _IncompleteCatalogBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Catálogo incompleto: solo se muestran los Pokémon descargados. '
              'Conéctate a Internet para descargar el resto.',
            ),
          ),
        ],
      ),
    );
  }
}

class _PokemonList extends StatelessWidget {
  const _PokemonList({
    required this.pokemons,
    required this.hasMore,
    required this.onLoadMore,
    required this.onRefresh,
  });

  final List<Pokemon> pokemons;
  final bool hasMore;
  final VoidCallback onLoadMore;
  final Future<void> Function() onRefresh;

  /// Ancho mínimo de una tarjeta; con más espacio caben más columnas.
  static const _minCardWidth = 360.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 1 columna en teléfono; 2 o más en tablet o en horizontal.
        final columns = math.max(
          1,
          (constraints.maxWidth / _minCardWidth).floor(),
        );
        final rows = (pokemons.length / columns).ceil();

        // Deslizar hacia abajo recarga la lista y sincroniza el catálogo.
        return RefreshIndicator(
          onRefresh: onRefresh,
          // Al acercarse al final, pide la siguiente página.
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (hasMore && notification.metrics.extentAfter < 600) {
                onLoadMore();
              }
              return false;
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: rows + (hasMore ? 1 : 0),
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                // El último elemento es el aviso de «Cargando más…».
                if (index == rows) return const _LoadingMore();

                return _PokemonRow(
                  pokemons: pokemons
                      .skip(index * columns)
                      .take(columns)
                      .toList(),
                  columns: columns,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// Una fila con hasta [columns] tarjetas del mismo ancho.
class _PokemonRow extends StatelessWidget {
  const _PokemonRow({required this.pokemons, required this.columns});

  final List<Pokemon> pokemons;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < columns; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: i < pokemons.length
                ? PokemonCard(
                    pokemon: pokemons[i],
                    color:
                        pokemonTypeColors[pokemons[i].primaryType?.name] ??
                        cardFallbackColor,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PokemonDetailPage(
                          pokemonId: pokemons[i].id,
                          preview: pokemons[i],
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}

class _LoadingMore extends StatelessWidget {
  const _LoadingMore();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text('Cargando más…'),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String message;

  /// Si es null, no se muestra el botón «Reintentar».
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final retry = onRetry;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: secondaryTextColor),
            ),
            if (retry != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
