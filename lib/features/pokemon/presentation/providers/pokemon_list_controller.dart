import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/connectivity/connection_monitor.dart';
import '../../../../core/connectivity/connection_status.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/repositories/pokemon_repository.dart';
import 'pokemon_filters_provider.dart';
import 'pokemon_list_provider.dart';
import 'search_text_provider.dart';

class PokemonListState {
  const PokemonListState({
    required this.pokemons,
    required this.fromApi,
    required this.hasMore,
    this.isLoadingMore = false,
    this.failure,
    this.loadedAt,
  });

  final List<Pokemon> pokemons;
  final bool fromApi;
  final bool hasMore;
  final bool isLoadingMore;
  final Failure? failure;
  final DateTime? loadedAt; // Null si los datos vienen de la bd
}

class PokemonListController extends AsyncNotifier<PokemonListState> {
  /// La búsqueda con la que se cargó la lista. loadMore pide más con la misma.
  PokemonQuery _query = const PokemonQuery();

  @override
  Future<PokemonListState> build() async {
    // Al perder o recuperar la conexión, la lista se carga desde el principio.
    ref.watch(
      connectionMonitorProvider.select((s) => s == ConnectionStatus.online),
    );

    // Al cambiar la búsqueda o los filtros, también.
    final filters = ref.watch(pokemonFiltersProvider);
    _query = PokemonQuery(
      text: ref.watch(searchTextProvider),
      typeId: filters.typeId,
      generationId: filters.generationId,
      sort: filters.sort,
    );

    // Se guarda para restaurarla al abrir la app, esto no debe retrasar la lista.
    ref.read(pokemonRepositoryProvider).saveQuery(_query);

    final page = await ref
        .read(pokemonRepositoryProvider)
        .getPokemonPage(offset: 0, query: _query);
    _checkConnectionIfFailed(page);

    return PokemonListState(
      pokemons: page.pokemons,
      fromApi: page.fromApi,
      hasMore: page.hasMore,
      failure: page.failure,
      loadedAt: page.fromApi ? DateTime.now() : null,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (state.isLoading || current == null) return;
    if (!current.hasMore || current.isLoadingMore) return;

    state = AsyncData(
      PokemonListState(
        pokemons: current.pokemons,
        fromApi: current.fromApi,
        hasMore: current.hasMore,
        isLoadingMore: true,
        loadedAt: current.loadedAt,
      ),
    );

    final page = await ref
        .read(pokemonRepositoryProvider)
        .getPokemonPage(offset: current.pokemons.length, query: _query);

    // Si mientras tanto cambió la conexión, la búsqueda o los filtros, la
    // lista ya se volvió a cargar.
    if (!ref.mounted) return;
    _checkConnectionIfFailed(page);

    state = AsyncData(
      PokemonListState(
        // Si la API falló, llegó todo lo de la base: se reemplaza la lista.
        pokemons: page.fromApi
            ? [...current.pokemons, ...page.pokemons]
            : page.pokemons,
        fromApi: page.fromApi,
        hasMore: page.hasMore,
        failure: page.failure,
        loadedAt: page.fromApi ? current.loadedAt : null,
      ),
    );
  }

  void _checkConnectionIfFailed(PokemonPage page) {
    final failure = page.failure;
    if (failure != null && failure is! CacheFailure) {
      ref.read(connectionMonitorProvider.notifier).checkNow();
    }
  }
}

final pokemonListControllerProvider =
    AsyncNotifierProvider<PokemonListController, PokemonListState>(
      PokemonListController.new,
    );
