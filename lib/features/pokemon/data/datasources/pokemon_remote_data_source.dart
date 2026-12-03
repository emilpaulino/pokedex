import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
// Oculta los errores de graphql para usar los nuestros
import 'package:graphql/client.dart' hide NetworkException, ServerException;

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/graphql_client_provider.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../dtos/pokemon_dto.dart';
import 'pokemon_queries.dart';

const requestTimeout = Duration(seconds: 30);
final _pageDocument = gql(fetchPokemonPageQuery);
final _listDocument = gql(fetchPokemonListQuery);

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
}

class PokemonRemoteDataSourceImpl implements PokemonRemoteDataSource {
  PokemonRemoteDataSourceImpl(this._client);

  final GraphQLClient _client;

  @override
  Future<List<PokemonDto>> fetchPokemonPage({
    required int limit,
    required int offset,
  }) {
    return _fetch(
      QueryOptions(
        document: _pageDocument,
        variables: {'limit': limit, 'offset': offset},
      ),
    );
  }

  @override
  Future<List<PokemonDto>> fetchPokemonList({
    required int limit,
    required int offset,
    required PokemonQuery query,
  }) {
    return _fetch(
      QueryOptions(
        document: _listDocument,
        variables: {
          'limit': limit,
          'offset': offset,
          'where': _listFilter(query),
          'orderBy': _listOrder(query.sort),
        },
      ),
    );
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

  /// Envía la consulta y traduce los errores a los nuestros.
  Future<List<PokemonDto>> _fetch(QueryOptions options) async {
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

    return list
        .map((e) => PokemonDto.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

final pokemonRemoteDataSourceProvider = Provider<PokemonRemoteDataSource>((
    ref,
    ) {
  return PokemonRemoteDataSourceImpl(ref.watch(graphQLClientProvider));
});