import '../../../../core/error/failures.dart';
import '../entities/pokemon.dart';
import '../entities/pokemon_type.dart';

/// Cómo se ordena la lista.
enum PokemonSort {
  /// Por número de Pokédex, de menor a mayor.
  number,

  /// Por nombre, de la A a la Z.
  name,

  /// Por total de estadísticas base, de mayor a menor.
  total,
}

/// Lo que la lista le pide al repositorio: búsqueda, filtros y orden.
class PokemonQuery {
  const PokemonQuery({
    this.text = '',
    this.typeId,
    this.generationId,
    this.sort = PokemonSort.number,
  });

  /// Nombre o número escrito en el buscador. Vacío significa «todos».
  final String text;

  /// Solo Pokémon de este tipo. Null: todos los tipos.
  final int? typeId;

  /// Solo Pokémon de esta generación. Null: todas.
  final int? generationId;

  final PokemonSort sort;
}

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
  /// Una página de la lista que cumple la búsqueda. Con Internet viene de la
  /// API y se guarda en la base de datos. Sin Internet, o si la API falla,
  /// viene de la base de datos.
  Future<PokemonPage> getPokemonPage({
    required int offset,
    required PokemonQuery query,
  });

  /// Los tipos guardados, para la hoja de filtros.
  Future<List<PokemonType>> getTypes();

  /// Las generaciones guardadas para la hoja de filtros.
  Future<List<int>> getGenerations();

  /// La búsqueda, los filtros y el orden guardados la última vez.
  Future<PokemonQuery> getSavedQuery();

  /// Guarda la búsqueda, los filtros y el orden para la próxima vez.
  Future<void> saveQuery(PokemonQuery query);

  /// Hora de la última sincronización exitosa.
  Stream<DateTime?> watchLastSync();

  /// Pide datos nuevos a la API y los guarda.
  Future<Failure?> refresh();
}