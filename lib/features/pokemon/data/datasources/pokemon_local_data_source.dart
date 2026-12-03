import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../dtos/pokemon_dto.dart';
import '../mappers/pokemon_mapper.dart';

class PokemonWithTypes {
  PokemonWithTypes(this.pokemon, this.species, this.types);

  final PokemonRow pokemon;
  final PokemonSpeciesRow species;
  final List<TypeRow> types;
}

abstract class PokemonLocalDataSource {
  /// Formas normales con su especie y sus tipos que cumplen la búsqueda,
  /// ordenadas por número. Se leen una vez.
  Future<List<PokemonWithTypes>> getPokemons(PokemonQuery search);

  /// Los tipos guardados, ordenados por id.
  Future<List<TypeRow>> getTypes();

  /// Las generaciones guardadas, sin repetir y de menor a mayor.
  Future<List<int>> getGenerations();

  /// La búsqueda, los filtros y el orden guardados la última vez.
  Future<PokemonQuery> getSavedQuery();

  /// Guarda la búsqueda, los filtros y el orden para la próxima vez.
  Future<void> saveQuery(PokemonQuery query);

  /// Guarda una página de la API sin duplicar nada.
  Future<void> savePokemonPage(List<PokemonDto> page, DateTime syncedAt);

  /// Progreso del sync (por qué página va, cuándo terminó, etc)
  Future<SyncMetadataRow?> getSyncMetadata(String resourceKey);
  Stream<SyncMetadataRow?> watchSyncMetadata(String resourceKey);
  Future<void> saveSyncMetadata(SyncMetadataCompanion data);
}

class PokemonLocalDataSourceImpl implements PokemonLocalDataSource {
  PokemonLocalDataSourceImpl(this._db);

  final AppDatabase _db;

  // Claves de AppSettings para la lista. El prefijo «list.» las agrupa.
  static const _searchKey = 'list.search';
  static const _typeKey = 'list.typeId';
  static const _generationKey = 'list.generationId';
  static const _sortKey = 'list.sort';

  @override
  Future<List<PokemonWithTypes>> getPokemons(PokemonQuery search) async {
    // Solo formas normales y, si hay búsqueda, por número o por nombre.
    Expression<bool> filter = _db.pokemons.isDefault.equals(true);
    final number = int.tryParse(search.text);
    if (number != null) {
      filter = filter & _db.pokemonSpecies.nationalDexNumber.equals(number);
    } else if (search.text.isNotEmpty) {
      filter = filter & _db.pokemonSpecies.displayName.like('%${search.text}%');
    }

    // Tipo: los Pokémon que lo tienen en cualquiera de sus dos espacios.
    final typeId = search.typeId;
    if (typeId != null) {
      final withType = _db.selectOnly(_db.pokemonTypes)
        ..addColumns([_db.pokemonTypes.pokemonId])
        ..where(_db.pokemonTypes.typeId.equals(typeId));
      filter = filter & _db.pokemons.id.isInQuery(withType);
    }

    // Generación de la especie.
    final generationId = search.generationId;
    if (generationId != null) {
      filter = filter & _db.pokemonSpecies.generationId.equals(generationId);
    }

    // Orden elegido; el número siempre desempata.
    final order = switch (search.sort) {
      PokemonSort.number => <OrderingTerm>[],
      PokemonSort.name => [OrderingTerm.asc(_db.pokemonSpecies.name)],
      PokemonSort.total => [OrderingTerm.desc(_db.pokemons.baseStatTotal)],
    };

    // Una sola consulta: forma normal + su especie + sus tipos.
    final query =
    _db.select(_db.pokemons).join([
      innerJoin(
        _db.pokemonSpecies,
        _db.pokemonSpecies.id.equalsExp(_db.pokemons.speciesId),
      ),
      leftOuterJoin(
        _db.pokemonTypes,
        _db.pokemonTypes.pokemonId.equalsExp(_db.pokemons.id),
      ),
      leftOuterJoin(
        _db.types,
        _db.types.id.equalsExp(_db.pokemonTypes.typeId),
      ),
    ])
      ..where(filter)
      ..orderBy([
        ...order,
        OrderingTerm.asc(_db.pokemonSpecies.nationalDexNumber),
        OrderingTerm.asc(_db.pokemonTypes.slot),
      ]);

    final rows = await query.get();

    // Agrupa cada forma con todos sus tipos.
    final result = <int, PokemonWithTypes>{};

    for (final row in rows) {
      final pokemon = row.readTable(_db.pokemons);
      final species = row.readTable(_db.pokemonSpecies);
      final type = row.readTableOrNull(_db.types);

      final entry = result.putIfAbsent(
        pokemon.id,
            () => PokemonWithTypes(pokemon, species, []),
      );
      if (type != null) entry.types.add(type);
    }

    return result.values.toList();
  }

  @override
  Future<List<TypeRow>> getTypes() {
    final query = _db.select(_db.types)
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    return query.get();
  }

  @override
  Future<List<int>> getGenerations() async {
    final generation = _db.pokemonSpecies.generationId;
    final query = _db.selectOnly(_db.pokemonSpecies, distinct: true)
      ..addColumns([generation])
      ..where(generation.isNotNull())
      ..orderBy([OrderingTerm.asc(generation)]);

    final rows = await query.get();
    return rows.map((row) => row.read(generation)!).toList();
  }

  @override
  Future<PokemonQuery> getSavedQuery() async {
    final query = _db.select(_db.appSettings)
      ..where((t) => t.key.like('list.%'));
    final rows = await query.get();
    final values = {for (final row in rows) row.key: row.value};

    return PokemonQuery(
      text: values[_searchKey] ?? '',
      typeId: int.tryParse(values[_typeKey] ?? ''),
      generationId: int.tryParse(values[_generationKey] ?? ''),
      sort:
      PokemonSort.values.asNameMap()[values[_sortKey]] ??
          PokemonSort.number,
    );
  }

  @override
  Future<void> saveQuery(PokemonQuery query) async {
    try {
      await _db.batch((batch) {
        batch.insertAllOnConflictUpdate(_db.appSettings, [
          AppSettingsCompanion.insert(key: _searchKey, value: query.text),
          AppSettingsCompanion.insert(
            key: _typeKey,
            value: query.typeId?.toString() ?? '',
          ),
          AppSettingsCompanion.insert(
            key: _generationKey,
            value: query.generationId?.toString() ?? '',
          ),
          AppSettingsCompanion.insert(key: _sortKey, value: query.sort.name),
        ]);
      });
    } catch (e) {
      throw CacheException(e.toString());
    }
  }

  @override
  Future<void> savePokemonPage(List<PokemonDto> page, DateTime syncedAt) async {
    final ids = page.map((dto) => dto.id).toList();

    final species = <int, PokemonSpeciesCompanion>{};
    final types = <int, TypesCompanion>{};
    final abilities = <int, AbilitiesCompanion>{};
    for (final dto in page) {
      species[dto.species.id] = toSpeciesCompanion(dto.species, syncedAt);
      for (final type in toTypeCompanions(dto)) {
        types[type.id.value] = type;
      }
      for (final ability in toAbilityCompanions(dto)) {
        abilities[ability.id.value] = ability;
      }
    }

    try {
      await _db.transaction(() async {
        await _db.batch((batch) {
          batch.insertAllOnConflictUpdate(
            _db.pokemonSpecies,
            species.values.toList(),
          );
          batch.insertAllOnConflictUpdate(_db.types, types.values.toList());
          batch.insertAllOnConflictUpdate(
            _db.abilities,
            abilities.values.toList(),
          );

          batch.insertAllOnConflictUpdate(_db.pokemons, [
            for (final dto in page) toPokemonCompanion(dto, syncedAt),
          ]);

          batch.deleteWhere(_db.pokemonTypes, (t) => t.pokemonId.isIn(ids));
          batch.deleteWhere(_db.pokemonAbilities, (t) => t.pokemonId.isIn(ids));
          for (final dto in page) {
            batch.insertAll(_db.pokemonTypes, toPokemonTypeCompanions(dto));
            batch.insertAll(
              _db.pokemonAbilities,
              toPokemonAbilityCompanions(dto),
            );
          }
        });
      });
    } catch (e) {
      throw CacheException(e.toString());
    }
  }

  @override
  Future<SyncMetadataRow?> getSyncMetadata(String resourceKey) {
    final query = _db.select(_db.syncMetadata)
      ..where((t) => t.resourceKey.equals(resourceKey));
    return query.getSingleOrNull();
  }

  @override
  Stream<SyncMetadataRow?> watchSyncMetadata(String resourceKey) {
    final query = _db.select(_db.syncMetadata)
      ..where((t) => t.resourceKey.equals(resourceKey));
    return query.watchSingleOrNull();
  }

  @override
  Future<void> saveSyncMetadata(SyncMetadataCompanion data) async {
    try {
      await _db.into(_db.syncMetadata).insertOnConflictUpdate(data);
    } catch (e) {
      throw CacheException(e.toString());
    }
  }
}

final pokemonLocalDataSourceProvider = Provider<PokemonLocalDataSource>((ref) {
  return PokemonLocalDataSourceImpl(ref.watch(appDatabaseProvider));
});