import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/sync/sync_status.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../dtos/pokemon_detail_dto.dart';
import '../dtos/pokemon_dto.dart';
import '../mappers/pokemon_mapper.dart';

class PokemonWithTypes {
  PokemonWithTypes(this.pokemon, this.species, this.types);

  final PokemonRow pokemon;
  final PokemonSpeciesRow species;
  final List<TypeRow> types;
}

/// Una habilidad con su marca de oculta para esta forma.
class AbilityWithHidden {
  AbilityWithHidden(this.ability, this.isHidden);

  final AbilityRow ability;
  final bool isHidden;
}

/// Lo que guarda la base sobre el detalle de una forma.
class PokemonDetailRows {
  PokemonDetailRows({
    required this.pokemon,
    required this.species,
    required this.types,
    required this.abilities,
    required this.eggGroups,
    required this.isComplete,
  });

  final PokemonRow pokemon;
  final PokemonSpeciesRow species;
  final List<TypeRow> types;
  final List<AbilityWithHidden> abilities;
  final List<EggGroupRow> eggGroups;

  /// Si el detalle de esta forma ya se descargó alguna vez.
  final bool isComplete;
}

abstract class PokemonLocalDataSource {
  /// Formas normales con su especie y sus tipos que cumplen la búsqueda,
  /// ordenadas por número. Se leen una vez.
  Future<List<PokemonWithTypes>> getPokemons(PokemonQuery search);

  /// El detalle de una forma. Null si la forma no está en la base.
  Future<PokemonDetailRows?> getPokemonDetail(int id);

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

  /// Guarda el detalle de una forma en una sola transacción.
  Future<void> savePokemonDetail(PokemonDetailDto dto, DateTime syncedAt);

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

  /// Clave de SyncMetadata que marca que el detalle de una forma ya se
  /// descargó, y cuándo.
  static String _detailKey(int id) => 'pokemon_detail:$id';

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
  Future<PokemonDetailRows?> getPokemonDetail(int id) async {
    // La forma y su especie.
    final mainQuery = _db.select(_db.pokemons).join([
      innerJoin(
        _db.pokemonSpecies,
        _db.pokemonSpecies.id.equalsExp(_db.pokemons.speciesId),
      ),
    ])..where(_db.pokemons.id.equals(id));
    final main = await mainQuery.getSingleOrNull();
    if (main == null) return null;

    final pokemon = main.readTable(_db.pokemons);
    final species = main.readTable(_db.pokemonSpecies);

    // Sus tipos, en orden.
    final typesQuery =
    _db.select(_db.pokemonTypes).join([
      innerJoin(
        _db.types,
        _db.types.id.equalsExp(_db.pokemonTypes.typeId),
      ),
    ])
      ..where(_db.pokemonTypes.pokemonId.equals(id))
      ..orderBy([OrderingTerm.asc(_db.pokemonTypes.slot)]);
    final typeRows = await typesQuery.get();

    // Sus habilidades: primero las normales, después la oculta.
    final abilitiesQuery =
    _db.select(_db.pokemonAbilities).join([
      innerJoin(
        _db.abilities,
        _db.abilities.id.equalsExp(_db.pokemonAbilities.abilityId),
      ),
    ])
      ..where(_db.pokemonAbilities.pokemonId.equals(id))
      ..orderBy([OrderingTerm.asc(_db.pokemonAbilities.isHidden)]);
    final abilityRows = await abilitiesQuery.get();

    // Los egg groups de su especie.
    final eggGroupsQuery = _db.select(_db.speciesEggGroups).join([
      innerJoin(
        _db.eggGroups,
        _db.eggGroups.id.equalsExp(_db.speciesEggGroups.eggGroupId),
      ),
    ])..where(_db.speciesEggGroups.speciesId.equals(species.id));
    final eggGroupRows = await eggGroupsQuery.get();

    // Si el detalle de esta forma ya se descargó alguna vez.
    final downloaded = await getSyncMetadata(_detailKey(id));

    return PokemonDetailRows(
      pokemon: pokemon,
      species: species,
      types: [for (final row in typeRows) row.readTable(_db.types)],
      abilities: [
        for (final row in abilityRows)
          AbilityWithHidden(
            row.readTable(_db.abilities),
            row.readTable(_db.pokemonAbilities).isHidden,
          ),
      ],
      eggGroups: [for (final row in eggGroupRows) row.readTable(_db.eggGroups)],
      isComplete: downloaded != null,
    );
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
    try {
      await _db.transaction(() async {
        await _db.batch((batch) => _writePage(batch, page, syncedAt));
      });
    } catch (e) {
      throw CacheException(e.toString());
    }
  }

  @override
  Future<void> savePokemonDetail(
      PokemonDetailDto dto,
      DateTime syncedAt,
      ) async {
    final pokemonId = dto.pokemon.id;
    final speciesId = dto.pokemon.species.id;

    try {
      await _db.transaction(() async {
        await _db.batch((batch) {
          // La parte común con el catálogo: especie, forma, tipos y
          // habilidades.
          _writePage(batch, [dto.pokemon], syncedAt);

          // El efecto de cada habilidad.
          dto.abilityEffects.forEach((abilityId, effect) {
            batch.update(
              _db.abilities,
              AbilitiesCompanion(effectSummary: Value(effect)),
              where: (t) => t.id.equals(abilityId),
            );
          });

          // Los egg groups de la especie: se reemplazan los que tenía.
          batch.insertAllOnConflictUpdate(
            _db.eggGroups,
            toEggGroupCompanions(dto),
          );
          batch.deleteWhere(
            _db.speciesEggGroups,
                (t) => t.speciesId.equals(speciesId),
          );
          batch.insertAll(_db.speciesEggGroups, toSpeciesEggGroupCompanions(dto));

          // La marca de que el detalle de esta forma ya se descargó.
          batch.insertAllOnConflictUpdate(_db.syncMetadata, [
            SyncMetadataCompanion(
              resourceKey: Value(_detailKey(pokemonId)),
              status: const Value(SyncStatus.success),
              lastSuccessAt: Value(syncedAt),
            ),
          ]);
        });
      });
    } catch (e) {
      throw CacheException(e.toString());
    }
  }

  /// Escribe en el batch una página de formas: especies, tipos y habilidades
  /// (sin duplicar), las formas, y sus tipos y habilidades (reemplazados).
  /// Lo usan el catálogo y el detalle.
  void _writePage(Batch batch, List<PokemonDto> page, DateTime syncedAt) {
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

    batch.insertAllOnConflictUpdate(
      _db.pokemonSpecies,
      species.values.toList(),
    );
    batch.insertAllOnConflictUpdate(_db.types, types.values.toList());
    batch.insertAllOnConflictUpdate(_db.abilities, abilities.values.toList());

    batch.insertAllOnConflictUpdate(_db.pokemons, [
      for (final dto in page) toPokemonCompanion(dto, syncedAt),
    ]);

    batch.deleteWhere(_db.pokemonTypes, (t) => t.pokemonId.isIn(ids));
    batch.deleteWhere(_db.pokemonAbilities, (t) => t.pokemonId.isIn(ids));
    for (final dto in page) {
      batch.insertAll(_db.pokemonTypes, toPokemonTypeCompanions(dto));
      batch.insertAll(_db.pokemonAbilities, toPokemonAbilityCompanions(dto));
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