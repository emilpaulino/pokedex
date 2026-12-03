import '../../../../core/error/failures.dart';
import '../entities/pokemon.dart';

/// Lo que devuelve el repositorio cuando la lista pide Pokémon.
class PokemonPage {
  const PokemonPage({
    required this.pokemons,
    required this.fromApi,
    required this.hasMore,
    this.failure,
  });

  /// Los Pokémon para mostrar.
  final List<Pokemon> pokemons;

  /// true: vinieron de la API. false: vinieron de la base de datos.
  final bool fromApi;

  /// Si se puede pedir otra página a la API.
  final bool hasMore;

  /// Si había Internet pero la API falló, por qué.
  final Failure? failure;
}

abstract class PokemonRepository {
  /// Una página de la lista. Con Internet viene de la API y se guarda en la
  /// base de datos; sin Internet, o si la API falla, viene de la base de datos.
  Future<PokemonPage> getPokemonPage({required int offset});

  /// Hora de la última sincronización exitosa.
  Stream<DateTime?> watchLastSync();

  /// Pide datos nuevos a la API y los guarda.
  Future<Failure?> refresh();
}
