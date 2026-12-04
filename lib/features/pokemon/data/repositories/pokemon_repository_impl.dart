import 'package:flutter/foundation.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../datasources/pokemon_local_data_source.dart';
import '../datasources/pokemon_remote_data_source.dart';
import '../dtos/pokemon_dto.dart';
import '../dtos/pokemon_detail_dto.dart';
import '../mappers/pokemon_mapper.dart';
import '../sync/pokemon_catalog_sync.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_type.dart';

class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl(
    this._local,
    this._remote,
    this._sync, {
    required this._isOnline,
  });

  final PokemonLocalDataSource _local;
  final PokemonRemoteDataSource _remote;
  final PokemonCatalogSync _sync;
  final bool Function() _isOnline;

  /// Cuántos Pokémon se piden a la API en cada página.
  static const pageSize = 50;

  @override
  Future<PokemonPage> getPokemonPage({
    required int offset,
    required PokemonQuery query,
  }) async {
    Failure? failure;

    if (_isOnline()) {
      try {
        final dtos = await _remote.fetchPokemonList(
          limit: pageSize,
          offset: offset,
          query: query,
        );
        await _saveLocally(dtos);
        debugPrint('[Lista] Página con offset $offset desde la API');

        return PokemonPage(
          pokemons: dtos.map(toPokemonEntityFromDto).toList(),
          fromApi: true,
          hasMore: dtos.length == pageSize,
        );
      } catch (error) {
        failure = toFailure(error);
        debugPrint(
          '[Lista] La API falló (${error.runtimeType}). '
          'Se lee la base de datos',
        );
      }
    }

    final rows = await _local.getPokemons(query);
    debugPrint('[Lista] ${rows.length} Pokémon desde la base de datos');

    return PokemonPage(
      pokemons: rows.map(toPokemonEntity).toList(),
      fromApi: false,
      hasMore: false,
      failure: failure,
    );
  }

  /// Guarda en la base lo que llegó de la API, para usarlo sin Internet.
  /// Si no se puede guardar, igual se muestra lo que llegó de la API.
  Future<void> _saveLocally(List<PokemonDto> dtos) async {
    try {
      await _local.savePokemonPage(dtos, DateTime.now());
    } on CacheException catch (error) {
      debugPrint('[Lista] No se pudo guardar la página: ${error.message}');
    }
  }

  @override
  Future<PokemonDetailResult> getPokemonDetail(int id) async {
    Failure? failure;

    if (_isOnline()) {
      try {
        final dto = await _remote.fetchPokemonDetail(id);
        await _saveDetailLocally(dto);
        debugPrint('[Detalle] Pokémon $id desde la API');

        return PokemonDetailResult(
          detail: toPokemonDetailFromDto(dto),
          fromApi: true,
        );
      } catch (error) {
        failure = toFailure(error);
        debugPrint(
          '[Detalle] La API falló (${error.runtimeType}). '
          'Se lee la base de datos',
        );
      }
    }

    final rows = await _local.getPokemonDetail(id);
    debugPrint(
      '[Detalle] Pokémon $id desde la base de datos'
      '${rows == null ? ' (no está guardado)' : ''}',
    );

    return PokemonDetailResult(
      detail: rows == null ? null : toPokemonDetailFromRows(rows),
      fromApi: false,
      failure: failure,
    );
  }

  @override
  Future<PokemonPage> getPokemonsByIds(List<int> ids) async {
    if (ids.isEmpty) {
      return const PokemonPage(pokemons: [], fromApi: false, hasMore: false);
    }

    Failure? failure;

    if (_isOnline()) {
      try {
        final dtos = await _remote.fetchPokemonsByIds(ids);
        await _saveLocally(dtos);
        debugPrint('[Favoritos] ${dtos.length} Pokémon desde la API');

        return PokemonPage(
          pokemons: _inOrder(ids, dtos.map(toPokemonEntityFromDto)),
          fromApi: true,
          hasMore: false,
        );
      } catch (error) {
        failure = toFailure(error);
        debugPrint(
          '[Favoritos] La API falló (${error.runtimeType}). '
          'Se lee la base de datos',
        );
      }
    }

    final rows = await _local.getPokemonsByIds(ids);
    debugPrint('[Favoritos] ${rows.length} Pokémon desde la base de datos');

    return PokemonPage(
      pokemons: _inOrder(ids, rows.map(toPokemonEntity)),
      fromApi: false,
      hasMore: false,
      failure: failure,
    );
  }

  /// Pone los Pokémon en el orden de [ids]. La API y la base los devuelven
  /// por id; los favoritos van del más reciente al más antiguo.
  static List<Pokemon> _inOrder(List<int> ids, Iterable<Pokemon> pokemons) {
    final byId = {for (final pokemon in pokemons) pokemon.id: pokemon};
    // `?` agrega el elemento solo si no es null (un id que no llegó).
    return [for (final id in ids) ?byId[id]];
  }

  @override
  Future<List<int>> getDefaultPokemonIds() => _local.getDefaultPokemonIds();

  Future<void> _saveDetailLocally(PokemonDetailDto dto) async {
    try {
      await _local.savePokemonDetail(dto, DateTime.now());
    } on CacheException catch (error) {
      debugPrint('[Detalle] No se pudo guardar: ${error.message}');
    }
  }

  @override
  Future<List<PokemonType>> getTypes() async {
    final rows = await _local.getTypes();
    return rows.map(toPokemonTypeEntity).toList();
  }

  @override
  Future<List<int>> getGenerations() => _local.getGenerations();

  @override
  Future<PokemonQuery> getSavedQuery() async {
    try {
      return await _local.getSavedQuery();
    } catch (error) {
      debugPrint('[Filtros] No se pudo leer lo guardado: $error');
      return const PokemonQuery();
    }
  }

  @override
  Future<void> saveQuery(PokemonQuery query) async {
    try {
      await _local.saveQuery(query);
    } on CacheException catch (error) {
      debugPrint('[Filtros] No se pudo guardar: ${error.message}');
    }
  }

  @override
  Stream<DateTime?> watchLastSync() {
    return _local
        .watchSyncMetadata(PokemonCatalogSync.key)
        .map((row) => row?.lastSuccessAt);
  }

  @override
  Future<Failure?> refresh() => _sync.sync();
}
