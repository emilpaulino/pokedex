import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokedex/app/app.dart';
import 'package:pokedex/core/error/failures.dart';
import 'package:pokedex/features/pokemon/domain/repositories/pokemon_repository.dart';
import 'package:pokedex/features/pokemon/presentation/providers/pokemon_list_provider.dart';
import 'package:pokedex/core/connectivity/connection_monitor.dart';
import 'package:pokedex/core/connectivity/connection_status.dart';
import 'package:pokedex/features/pokemon/domain/entities/pokemon_type.dart';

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
          connectionMonitorProvider.overrideWith(FakeConnectionMonitor.new),
        ],
        child: const PokedexApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pokédex'), findsOneWidget);
    expect(find.textContaining('Aún no hay Pokémon guardados'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
