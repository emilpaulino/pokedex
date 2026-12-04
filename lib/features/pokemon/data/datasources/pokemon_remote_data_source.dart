import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart' hide NetworkException, ServerException;

import '../../../../core/error/exceptions.dart';
import '../../../../core/l10n/app_languages.dart';
import '../../../../core/network/graphql_client_provider.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../dtos/pokemon_detail_dto.dart';
import '../dtos/pokemon_dto.dart';
import 'pokemon_queries.dart';

const requestTimeout = Duration(seconds: 30);
final _pageDocument = gql(fetchPokemonPageQuery);
final _listDocument = gql(fetchPokemonListQuery);
final _detailDocument = gql(fetchPokemonDetailQuery);

abstract class PokemonRemoteDataSource {
  /// Todas las formas, para el sync.
  Future<List<PokemonDto>> fetchPokemonPage({
    required int limit,
    required int offset,
  });

  /// Solo las formas normales que cumplen la búsqueda y los filtros, en el
  /// orden elegido, para la lista.
  Future<List<PokemonDto>> fetchPokemonList({
    required int limit,
    required int offset,
    required PokemonQuery query,
  });

  /// El detalle de una forma, con la descripción de sus habilidades y los
  /// egg groups de su especie.
  Future<PokemonDetailDto> fetchPokemonDetail(int id);

  /// Las formas con esos ids (normales o no), ordenadas por id. Para los
  /// favoritos.
  Future<List<PokemonDto>> fetchPokemonsByIds(List<int> ids);
}

class PokemonRemoteDataSourceImpl implements PokemonRemoteDataSource {
  PokemonRemoteDataSourceImpl(this._client);

  final GraphQLClient _client;

  @override
  Future<List<PokemonDto>> fetchPokemonPage({
    required int limit,
    required int offset,
  }) async {
    final rows = await _fetch(
      QueryOptions(
        document: _pageDocument,
        variables: {
          'limit': limit,
          'offset': offset,
          'languages': appLanguages,
        },
      ),
    );
    return rows.map(PokemonDto.fromJson).toList();
  }

  @override
  Future<List<PokemonDto>> fetchPokemonList({
    required int limit,
    required int offset,
    required PokemonQuery query,
  }) async {
    final rows = await _fetch(
      QueryOptions(
        document: _listDocument,
        variables: {
          'limit': limit,
          'offset': offset,
          'where': _listFilter(query),
          'orderBy': _listOrder(query.sort),
          'languages': appLanguages,
        },
      ),
    );
    return rows.map(PokemonDto.fromJson).toList();
  }

  @override
  Future<PokemonDetailDto> fetchPokemonDetail(int id) async {
    final rows = await _fetch(
      QueryOptions(
        document: _detailDocument,
        variables: {'id': id, 'languages': appLanguages},
      ),
    );
    if (rows.isEmpty) {
      throw ServerException('La API no tiene el Pokémon $id');
    }
    return PokemonDetailDto.fromJson(rows.first);
  }

  @override
  Future<List<PokemonDto>> fetchPokemonsByIds(List<int> ids) async {
    final rows = await _fetch(
      QueryOptions(
        document: _listDocument,
        variables: {
          'limit': ids.length,
          'offset': 0,
          'where': {
            'id': {'_in': ids},
          },
          'orderBy': [
            {'id': 'asc'},
          ],
          'languages': appLanguages,
        },
      ),
    );
    return rows.map(PokemonDto.fromJson).toList();
  }

  /// Arma el filtro de GraphQL. Cada filtro es una condición de `_and`:
  /// formas normales, búsqueda (número o nombre), tipo y generación.
  static Map<String, dynamic> _listFilter(PokemonQuery query) {
    final text = query.text;
    final number = int.tryParse(text);
    final typeId = query.typeId;
    final generationId = query.generationId;

    return {
      '_and': [
        {
          'is_default': {'_eq': true},
        },
        if (number != null)
          {
            'id': {'_eq': number},
          }
        else if (text.isNotEmpty)
          {
            'pokemonspecy': {
              'pokemonspeciesnames': {
                'language': {
                  'name': {'_eq': 'en'},
                },
                'name': {'_ilike': '%$text%'},
              },
            },
          },
        if (typeId != null)
          {
            'pokemontypes': {
              'type': {
                'id': {'_eq': typeId},
              },
            },
          },
        if (generationId != null)
          {
            'pokemonspecy': {
              'generation_id': {'_eq': generationId},
            },
          },
      ],
    };
  }

  /// Arma el orden de GraphQL. El id siempre desempata, para que las páginas
  /// no repitan ni se salten Pokémon.
  static List<Map<String, dynamic>> _listOrder(PokemonSort sort) {
    final main = switch (sort) {
      PokemonSort.number => <Map<String, dynamic>>[],
      PokemonSort.name => [
        {
          'pokemonspecy': {'name': 'asc'},
        },
      ],
      PokemonSort.total => [
        {
          'pokemonstats_aggregate': {
            'sum': {'base_stat': 'desc'},
          },
        },
      ],
    };

    return [
      ...main,
      {'id': 'asc'},
    ];
  }

  /// Envía la consulta, traduce los errores a los nuestros y devuelve la
  /// lista `pokemon` de la respuesta tal como llegó.
  Future<List<Map<String, dynamic>>> _fetch(QueryOptions options) async {
    final QueryResult result;

    try {
      result = await _client.query(options).timeout(requestTimeout);
    } on TimeoutException {
      throw const RequestTimeoutException();
    }

    if (result.hasException) {
      final error = result.exception!;
      final linkError = error.linkException;

      int? statusCode;

      if (linkError is HttpLinkServerException) {
        statusCode = linkError.response.statusCode;
      }
      if (linkError is HttpLinkParserException) {
        statusCode = linkError.response.statusCode;
      }

      if (statusCode != null) {
        if (statusCode == 429) throw const RateLimitException();
        throw ServerException('HTTP $statusCode');
      }

      if (linkError != null) {
        throw NetworkException(linkError.toString());
      }

      throw ServerException(error.graphqlErrors.toString());
    }

    final list = result.data?['pokemon'] as List<dynamic>?;
    if (list == null) {
      throw const ServerException('La respuesta no trajo Pokémon');
    }

    return list.cast<Map<String, dynamic>>();
  }
}

final pokemonRemoteDataSourceProvider = Provider<PokemonRemoteDataSource>((
  ref,
) {
  return PokemonRemoteDataSourceImpl(ref.watch(graphQLClientProvider));
});
