import '../../../../core/error/failures.dart';
import '../entities/pokemon.dart';
import '../entities/pokemon_type.dart';
import '../entities/pokemon_detail.dart';

enum PokemonSort { number, name, total }

class PokemonQuery {
  const PokemonQuery({
    this.text = '',
    this.typeId,
    this.generationId,
    this.sort = PokemonSort.number,
  });

  final String text;
  final int? typeId;
  final int? generationId;
  final PokemonSort sort;
}

class PokemonPage {
  const PokemonPage({
    required this.pokemons,
    required this.fromApi,
    required this.hasMore,
    this.failure,
  });

  final List<Pokemon> pokemons;
  final bool fromApi;
  final bool hasMore;
  final Failure? failure;
}

class PokemonDetailResult {
  const PokemonDetailResult({
    required this.detail,
    required this.fromApi,
    this.failure,
  });

  final PokemonDetail? detail;
  final bool fromApi;
  final Failure? failure;
}

abstract class PokemonRepository {
  Future<PokemonPage> getPokemonPage({
    required int offset,
    required PokemonQuery query,
  });

  Future<PokemonDetailResult> getPokemonDetail(int id);

  /// Los Pokémon con esos ids (pueden ser formas), en el mismo orden de la
  /// lista. Con Internet vienen de la API y se guardan; sin Internet o si la
  /// API falla, de la base. Para los favoritos.
  Future<PokemonPage> getPokemonsByIds(List<int> ids);

  /// Los ids de las formas normales guardadas en la base (el catálogo). La
  /// trivia elige de aquí al azar.
  Future<List<int>> getDefaultPokemonIds();
  Future<List<PokemonType>> getTypes();
  Future<List<int>> getGenerations();
  Future<PokemonQuery> getSavedQuery();
  Future<void> saveQuery(PokemonQuery query);
  Stream<DateTime?> watchLastSync();
  Future<Failure?> refresh();
}
