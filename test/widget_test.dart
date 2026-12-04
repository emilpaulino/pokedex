import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokedex/app/app.dart';
import 'package:pokedex/core/error/failures.dart';
import 'package:pokedex/features/pokemon/domain/repositories/pokemon_repository.dart';
import 'package:pokedex/features/pokemon/presentation/providers/pokemon_list_provider.dart';
import 'package:pokedex/core/connectivity/connection_monitor.dart';
import 'package:pokedex/core/connectivity/connection_status.dart';
import 'package:pokedex/features/pokemon/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:pokedex/features/favorites/presentation/providers/favorites_providers.dart';

/// Repositorio falso: no usa Internet ni la base de datos.
class FakePokemonRepository implements PokemonRepository {
  @override
  Future<PokemonPage> getPokemonPage({
    required int offset,
    required PokemonQuery query,
  }) async => const PokemonPage(pokemons: [], fromApi: false, hasMore: false);

  @override
  Future<List<PokemonType>> getTypes() async => const [];

  @override
  Future<List<int>> getGenerations() async => const [];

  @override
  Future<Failure?> refresh() async => null;

  @override
  Stream<DateTime?> watchLastSync() => Stream.value(null);

  @override
  Future<PokemonQuery> getSavedQuery() async => const PokemonQuery();

  @override
  Future<void> saveQuery(PokemonQuery query) async {}

  @override
  Future<PokemonDetailResult> getPokemonDetail(int id) async =>
      const PokemonDetailResult(detail: null, fromApi: false);

  @override
  Future<PokemonPage> getPokemonsByIds(List<int> ids) async =>
      const PokemonPage(pokemons: [], fromApi: false, hasMore: false);
}

/// Favoritos falsos: siempre vacíos, sin base de datos.
class FakeFavoritesRepository implements FavoritesRepository {
  @override
  Stream<List<int>> watchFavoriteIds() => Stream.value(const []);

  @override
  Future<void> add(int pokemonId) async {}

  @override
  Future<void> remove(int pokemonId) async {}
}

/// Monitor falso: siempre "en línea", sin consultar la red.
class FakeConnectionMonitor extends ConnectionMonitor {
  @override
  ConnectionStatus build() => ConnectionStatus.online;
}

void main() {
  testWidgets('La app abre en la Pokédex vacía', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pokemonRepositoryProvider.overrideWithValue(FakePokemonRepository()),
          favoritesRepositoryProvider.overrideWithValue(
            FakeFavoritesRepository(),
          ),
          connectionMonitorProvider.overrideWith(FakeConnectionMonitor.new),
        ],
        child: const PokedexApp(),
      ),
    );
    await tester.pumpAndSettle();

    // «Pokédex» también es el nombre de la pestaña: se busca en la barra.
    expect(find.widgetWithText(AppBar, 'Pokédex'), findsOneWidget);
    expect(find.textContaining('Aún no hay Pokémon guardados'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
