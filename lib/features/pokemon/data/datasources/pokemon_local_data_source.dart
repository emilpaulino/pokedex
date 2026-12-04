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

/// Una fila con sus nombres en cada idioma: {'es': 'Fuego', 'en': 'Fire'}.
class WithNames<T> {
  WithNames(this.row, this.names);

  final T row;
  final Map<String, String> names;
}

class PokemonWithTypes {
  PokemonWithTypes(this.pokemon, this.species, this.types);

  final PokemonRow pokemon;
  final PokemonSpeciesRow species;
  final List<WithNames<TypeRow>> types;
}

/// Una habilidad de esta forma, con su marca de oculta, sus nombres y sus
/// descripciones en cada idioma
class AbilityWithHidden {
  AbilityWithHidden(this.ability, this.isHidden, this.names, this.descriptions);

  final AbilityRow ability;
  final bool isHidden;
  final Map<String, String> names;
  final Map<String, String> descriptions;
}

/// Una fila de la tabla de efectividad con su tipo atacante (y sus nombres).
class EfficacyWithType {
  EfficacyWithType(this.row, this.attackingType);

  final TypeEfficacyRow row;
  final WithNames<TypeRow> attackingType;
}

/// Una fila de movimientos con su movimiento, su tipo y los nombres del
/// movimiento en cada idioma.
class MoveWithNames {
  MoveWithNames(this.row, this.move, this.type, this.names);

  final PokemonMoveRow row;
  final MoveRow move;
  final WithNames<TypeRow> type;
  final Map<String, String> names;
}

/// Lo que guarda la base sobre el detalle de una forma
class PokemonDetailRows {
  PokemonDetailRows({
    required this.pokemon,
    required this.species,
    required this.types,
    required this.abilities,
    required this.eggGroups,
    required this.forms,
    required this.chainSpecies,
    required this.evolutions,
    required this.efficacies,
    required this.games,
    required this.moves,
    required this.versionGroups,
    required this.isComplete,
  });

  final PokemonRow pokemon;
  final PokemonSpeciesRow species;
  final List<WithNames<TypeRow>> types;
  final List<AbilityWithHidden> abilities;
  final List<WithNames<EggGroupRow>> eggGroups;
  final List<WithNames<PokemonRow>> forms;

  /// Las especies de su cadena de evolución (vacía si no se ha descargado).
  final List<PokemonSpeciesRow> chainSpecies;

  /// Las evoluciones de la cadena, con el nombre del objeto en cada idioma.
  final List<WithNames<EvolutionRow>> evolutions;

  /// La tabla de efectividad contra sus tipos.
  final List<EfficacyWithType> efficacies;

  /// Los juegos en que aparece, con sus nombres.
  final List<WithNames<PokemonGameRow>> games;

  /// Sus movimientos de todos los grupos de juegos.
  final List<MoveWithNames> moves;

  /// Los grupos de juegos de esos movimientos, del más antiguo al más
  /// reciente.
  final List<WithNames<VersionGroupRow>> versionGroups;

  final bool isComplete;
}

abstract class PokemonLocalDataSource {
  /// Formas normales con su especie y sus tipos que cumplen la búsqueda,
  /// ordenadas por número. Se leen una vez.
  Future<List<PokemonWithTypes>> getPokemons(PokemonQuery search);

  /// Las formas con esos ids (normales o no) con su especie y sus tipos,
  /// ordenadas por id. Para los favoritos.
  Future<List<PokemonWithTypes>> getPokemonsByIds(List<int> ids);

  /// Los ids de las formas normales guardadas.
  Future<List<int>> getDefaultPokemonIds();

  /// El detalle de una forma. Null si la forma no está en la base.
  Future<PokemonDetailRows?> getPokemonDetail(int id);

  /// Los tipos guardados con sus nombres, ordenados por id.
  Future<List<WithNames<TypeRow>>> getTypes();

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

    return _pokemonsWithTypes(filter, [
      ...order,
      OrderingTerm.asc(_db.pokemonSpecies.nationalDexNumber),
    ]);
  }

  @override
  Future<List<int>> getDefaultPokemonIds() async {
    final id = _db.pokemons.id;
    final query = _db.selectOnly(_db.pokemons)
      ..addColumns([id])
      ..where(_db.pokemons.isDefault.equals(true));
    return [for (final row in await query.get()) row.read(id)!];
  }

  @override
  Future<List<PokemonWithTypes>> getPokemonsByIds(List<int> ids) {
    return _pokemonsWithTypes(_db.pokemons.id.isIn(ids), [
      OrderingTerm.asc(_db.pokemons.id),
    ]);
  }

  /// Formas con su especie y sus tipos (con nombres) que cumplen [filter],
  /// en el orden [order]. Una sola consulta con joins; los tipos de cada
  /// forma se agrupan en Dart. La usan la lista y los favoritos.
  Future<List<PokemonWithTypes>> _pokemonsWithTypes(
    Expression<bool> filter,
    List<OrderingTerm> order,
  ) async {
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
          ..orderBy([...order, OrderingTerm.asc(_db.pokemonTypes.slot)]);

    final rows = await query.get();
    final typeNames = await _typeNames();

    // Agrupa cada forma con todos sus tipos (y sus nombres).
    final result = <int, PokemonWithTypes>{};

    for (final row in rows) {
      final pokemon = row.readTable(_db.pokemons);
      final species = row.readTable(_db.pokemonSpecies);
      final type = row.readTableOrNull(_db.types);

      final entry = result.putIfAbsent(
        pokemon.id,
        () => PokemonWithTypes(pokemon, species, []),
      );
      if (type != null) {
        entry.types.add(WithNames(type, typeNames[type.id] ?? const {}));
      }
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

    // Las formas guardadas de su especie: la normal primero, después por id.
    final formsQuery = _db.select(_db.pokemons)
      ..where((t) => t.speciesId.equals(species.id))
      ..orderBy([
        (t) => OrderingTerm.desc(t.isDefault),
        (t) => OrderingTerm.asc(t.id),
      ]);
    final forms = await formsQuery.get();

    // Los nombres de esas formas, por id.
    final formNamesQuery = _db.select(_db.pokemonFormNames)
      ..where((t) => t.pokemonId.isIn([for (final f in forms) f.id]));
    final formNames = <int, Map<String, String>>{};
    for (final row in await formNamesQuery.get()) {
      formNames.putIfAbsent(row.pokemonId, () => {})[row.languageCode] =
          row.name;
    }

    // Sus tipos, en orden, con sus nombres.
    final typesQuery =
        _db.select(_db.pokemonTypes).join([
            innerJoin(
              _db.types,
              _db.types.id.equalsExp(_db.pokemonTypes.typeId),
            ),
          ])
          ..where(_db.pokemonTypes.pokemonId.equals(id))
          ..orderBy([OrderingTerm.asc(_db.pokemonTypes.slot)]);
    final types = [
      for (final row in await typesQuery.get()) row.readTable(_db.types),
    ];
    final typeNames = await _typeNames();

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

    // Los nombres y descripciones de esas habilidades, por id.
    final abilityIds = [
      for (final row in abilityRows) row.readTable(_db.abilities).id,
    ];
    final abilityTextsQuery = _db.select(_db.abilityNames)
      ..where((t) => t.abilityId.isIn(abilityIds));
    final abilityNames = <int, Map<String, String>>{};
    final abilityDescriptions = <int, Map<String, String>>{};
    for (final text in await abilityTextsQuery.get()) {
      abilityNames.putIfAbsent(text.abilityId, () => {})[text.languageCode] =
          text.name;
      final description = text.description;
      if (description != null) {
        abilityDescriptions.putIfAbsent(
          text.abilityId,
          () => {},
        )[text.languageCode] = description;
      }
    }

    // Los egg groups de su especie.
    final eggGroupsQuery = _db.select(_db.speciesEggGroups).join([
      innerJoin(
        _db.eggGroups,
        _db.eggGroups.id.equalsExp(_db.speciesEggGroups.eggGroupId),
      ),
    ])..where(_db.speciesEggGroups.speciesId.equals(species.id));
    final eggGroups = [
      for (final row in await eggGroupsQuery.get())
        row.readTable(_db.eggGroups),
    ];

    // Los nombres de esos egg groups, por id.
    final eggGroupNamesQuery = _db.select(_db.eggGroupNames)
      ..where((t) => t.eggGroupId.isIn([for (final g in eggGroups) g.id]));
    final eggGroupNames = <int, Map<String, String>>{};
    for (final row in await eggGroupNamesQuery.get()) {
      eggGroupNames.putIfAbsent(row.eggGroupId, () => {})[row.languageCode] =
          row.name;
    }

    // La cadena de evolución, si ya se guardó. La guarda el detalle de
    // cualquier especie de la cadena.
    final chainId = species.evolutionChainId;
    final chainSpecies = chainId == null
        ? <PokemonSpeciesRow>[]
        : await (_db.select(
            _db.pokemonSpecies,
          )..where((t) => t.evolutionChainId.equals(chainId))).get();
    final evolutionRows =
        await (_db.select(_db.evolutions)
              ..where(
                (t) =>
                    t.fromSpeciesId.isIn([for (final s in chainSpecies) s.id]),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.toSpeciesId)]))
            .get();
    final itemNames = await _itemNames([
      for (final e in evolutionRows) ?e.item,
    ]);

    // Lo que le hace cada tipo atacante a sus tipos.
    final efficacyQuery =
        _db.select(_db.typeEfficacies).join([
          innerJoin(
            _db.types,
            _db.types.id.equalsExp(_db.typeEfficacies.attackingTypeId),
          ),
        ])..where(
          _db.typeEfficacies.defendingTypeId.isIn([
            for (final t in types) t.id,
          ]),
        );
    final efficacies = [
      for (final row in await efficacyQuery.get())
        EfficacyWithType(
          row.readTable(_db.typeEfficacies),
          WithNames(
            row.readTable(_db.types),
            typeNames[row.readTable(_db.types).id] ?? const {},
          ),
        ),
    ];

    // Los juegos en que aparece, en orden de salida.
    final gameRows =
        await (_db.select(_db.pokemonGames)
              ..where((t) => t.pokemonId.equals(id))
              ..orderBy([(t) => OrderingTerm.asc(t.versionId)]))
            .get();
    final gameNames = await _gameNames([for (final g in gameRows) g.gameName]);

    // Sus movimientos, con el movimiento y su tipo (un join), y los nombres.
    final movesQuery = _db.select(_db.pokemonMoves).join([
      innerJoin(_db.moves, _db.moves.id.equalsExp(_db.pokemonMoves.moveId)),
      innerJoin(_db.types, _db.types.id.equalsExp(_db.moves.typeId)),
    ])..where(_db.pokemonMoves.pokemonId.equals(id));
    final moveRows = await movesQuery.get();
    final moveIds = {for (final row in moveRows) row.readTable(_db.moves).id};
    final moveNames = <int, Map<String, String>>{};
    final moveNamesQuery = _db.select(_db.moveNames)
      ..where((t) => t.moveId.isIn(moveIds));
    for (final row in await moveNamesQuery.get()) {
      moveNames.putIfAbsent(row.moveId, () => {})[row.languageCode] = row.name;
    }

    // Los grupos de juegos de esos movimientos, con sus nombres.
    final versionGroupIds = {
      for (final row in moveRows)
        row.readTable(_db.pokemonMoves).versionGroupId,
    };
    final versionGroupsQuery = _db.select(_db.versionGroups)
      ..where((t) => t.id.isIn(versionGroupIds))
      ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]);
    final versionGroups = await versionGroupsQuery.get();
    final versionGroupNames = <int, Map<String, String>>{};
    final versionGroupNamesQuery = _db.select(_db.versionGroupNames)
      ..where((t) => t.versionGroupId.isIn(versionGroupIds));
    for (final row in await versionGroupNamesQuery.get()) {
      versionGroupNames.putIfAbsent(
        row.versionGroupId,
        () => {},
      )[row.languageCode] = row.name;
    }

    // Si el detalle de esta forma ya se descargó alguna vez.
    final downloaded = await getSyncMetadata(_detailKey(id));

    return PokemonDetailRows(
      pokemon: pokemon,
      species: species,
      types: [
        for (final type in types)
          WithNames(type, typeNames[type.id] ?? const {}),
      ],
      abilities: [
        for (final row in abilityRows)
          AbilityWithHidden(
            row.readTable(_db.abilities),
            row.readTable(_db.pokemonAbilities).isHidden,
            abilityNames[row.readTable(_db.abilities).id] ?? const {},
            abilityDescriptions[row.readTable(_db.abilities).id] ?? const {},
          ),
      ],
      eggGroups: [
        for (final group in eggGroups)
          WithNames(group, eggGroupNames[group.id] ?? const {}),
      ],
      forms: [
        for (final form in forms)
          WithNames(form, formNames[form.id] ?? const {}),
      ],
      chainSpecies: chainSpecies,
      evolutions: [
        for (final e in evolutionRows)
          WithNames(e, itemNames[e.item] ?? const {}),
      ],
      efficacies: efficacies,
      games: [
        for (final g in gameRows)
          WithNames(g, gameNames[g.gameName] ?? const {}),
      ],
      moves: [
        for (final row in moveRows)
          MoveWithNames(
            row.readTable(_db.pokemonMoves),
            row.readTable(_db.moves),
            WithNames(
              row.readTable(_db.types),
              typeNames[row.readTable(_db.types).id] ?? const {},
            ),
            moveNames[row.readTable(_db.moves).id] ?? const {},
          ),
      ],
      versionGroups: [
        for (final group in versionGroups)
          WithNames(group, versionGroupNames[group.id] ?? const {}),
      ],
      isComplete: downloaded != null,
    );
  }

  /// Los nombres de esos objetos en cada idioma, por nombre interno.
  Future<Map<String, Map<String, String>>> _itemNames(
    List<String> items,
  ) async {
    final query = _db.select(_db.itemNames)
      ..where((t) => t.itemName.isIn(items));
    final names = <String, Map<String, String>>{};
    for (final row in await query.get()) {
      names.putIfAbsent(row.itemName, () => {})[row.languageCode] = row.name;
    }
    return names;
  }

  /// Los nombres de esos juegos en cada idioma, por nombre interno.
  Future<Map<String, Map<String, String>>> _gameNames(
    List<String> games,
  ) async {
    final query = _db.select(_db.gameNames)
      ..where((t) => t.gameName.isIn(games));
    final names = <String, Map<String, String>>{};
    for (final row in await query.get()) {
      names.putIfAbsent(row.gameName, () => {})[row.languageCode] = row.name;
    }
    return names;
  }

  @override
  Future<List<WithNames<TypeRow>>> getTypes() async {
    final query = _db.select(_db.types)
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    final rows = await query.get();
    final names = await _typeNames();
    return [for (final row in rows) WithNames(row, names[row.id] ?? const {})];
  }

  /// Los nombres de todos los tipos, por id: {10: {'es': 'Fuego', ...}}.
  /// Son pocas filas (18 tipos por cada idioma), así que se leen todas.
  Future<Map<int, Map<String, String>>> _typeNames() async {
    final rows = await _db.select(_db.typeNames).get();
    final names = <int, Map<String, String>>{};
    for (final row in rows) {
      names.putIfAbsent(row.typeId, () => {})[row.languageCode] = row.name;
    }
    return names;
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
          // habilidades, con sus nombres.
          _writePage(batch, [dto.pokemon], syncedAt);

          // La descripción de cada habilidad en cada idioma. La fila ya la
          // creó _writePage con el nombre; aquí solo se completa.
          dto.abilityDescriptions.forEach((abilityId, texts) {
            texts.forEach((languageCode, description) {
              batch.update(
                _db.abilityNames,
                AbilityNamesCompanion(description: Value(description)),
                where: (t) =>
                    t.abilityId.equals(abilityId) &
                    t.languageCode.equals(languageCode),
              );
            });
          });

          // Los egg groups y sus nombres (cada nombre después de su egg
          // group); los de la especie se reemplazan.
          batch.insertAllOnConflictUpdate(
            _db.eggGroups,
            toEggGroupCompanions(dto),
          );
          batch.insertAllOnConflictUpdate(
            _db.eggGroupNames,
            toEggGroupNameCompanions(dto),
          );
          batch.deleteWhere(
            _db.speciesEggGroups,
            (t) => t.speciesId.equals(speciesId),
          );
          batch.insertAll(
            _db.speciesEggGroups,
            toSpeciesEggGroupCompanions(dto),
          );

          // Evoluciones, efectividad de tipos y juegos.
          _writeEvolutions(batch, dto, syncedAt);
          _writeEfficacies(batch, dto);
          _writeGames(batch, dto);
          _writeMoves(batch, dto);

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
  /// con sus nombres, las formas, y sus tipos, habilidades y
  /// nombres de forma. Lo usan el catálogo y el detalle.
  void _writePage(Batch batch, List<PokemonDto> page, DateTime syncedAt) {
    final ids = page.map((dto) => dto.id).toList();

    final species = <int, PokemonSpeciesCompanion>{};
    final types = <int, TypesCompanion>{};
    final typeNames = <String, TypeNamesCompanion>{};
    final abilities = <int, AbilitiesCompanion>{};
    final abilityNames = <String, AbilityNamesCompanion>{};
    for (final dto in page) {
      species[dto.species.id] = toSpeciesCompanion(dto.species, syncedAt);
      for (final type in toTypeCompanions(dto)) {
        types[type.id.value] = type;
      }
      for (final name in toTypeNameCompanions(dto)) {
        typeNames['${name.typeId.value}:${name.languageCode.value}'] = name;
      }
      for (final ability in toAbilityCompanions(dto)) {
        abilities[ability.id.value] = ability;
      }
      for (final name in toAbilityNameCompanions(dto)) {
        abilityNames['${name.abilityId.value}:${name.languageCode.value}'] =
            name;
      }
    }

    batch.insertAllOnConflictUpdate(
      _db.pokemonSpecies,
      species.values.toList(),
    );
    batch.insertAllOnConflictUpdate(_db.types, types.values.toList());
    batch.insertAllOnConflictUpdate(_db.typeNames, typeNames.values.toList());
    batch.insertAllOnConflictUpdate(_db.abilities, abilities.values.toList());
    batch.insertAllOnConflictUpdate(
      _db.abilityNames,
      abilityNames.values.toList(),
    );

    batch.insertAllOnConflictUpdate(_db.pokemons, [
      for (final dto in page) toPokemonCompanion(dto, syncedAt),
    ]);

    // Lo que pertenece solo a cada forma se reemplaza: queda igual a lo que
    // dice la API (si un tipo o un nombre ya no viene, se borra).
    batch.deleteWhere(_db.pokemonTypes, (t) => t.pokemonId.isIn(ids));
    batch.deleteWhere(_db.pokemonAbilities, (t) => t.pokemonId.isIn(ids));
    batch.deleteWhere(_db.pokemonFormNames, (t) => t.pokemonId.isIn(ids));
    for (final dto in page) {
      batch.insertAll(_db.pokemonTypes, toPokemonTypeCompanions(dto));
      batch.insertAll(_db.pokemonAbilities, toPokemonAbilityCompanions(dto));
      batch.insertAll(_db.pokemonFormNames, toPokemonFormNameCompanions(dto));
    }
  }

  /// La cadena de evolución de la especie:
  /// - las especies de la cadena, para que cada evolución tenga a quién
  ///   apuntar aunque el catálogo esté a medias (clave foránea);
  /// - el número de cadena en esas especies, para leerla sin Internet;
  /// - las evoluciones de la cadena (reemplazadas) y los nombres de los
  ///   objetos.
  void _writeEvolutions(Batch batch, PokemonDetailDto dto, DateTime syncedAt) {
    final chainId = dto.evolutionChainId;
    if (chainId == null) return;
    final ids = [for (final s in dto.chain) s.species.id];

    // El companion de la especie no incluye evolutionChainId: no lo borra.
    batch.insertAllOnConflictUpdate(_db.pokemonSpecies, [
      for (final s in dto.chain) toSpeciesCompanion(s.species, syncedAt),
    ]);
    batch.update(
      _db.pokemonSpecies,
      PokemonSpeciesCompanion(evolutionChainId: Value(chainId)),
      where: (t) => t.id.isIn(ids),
    );
    batch.deleteWhere(
      _db.evolutions,
      (t) => t.fromSpeciesId.isIn(ids) | t.toSpeciesId.isIn(ids),
    );
    batch.insertAll(_db.evolutions, toEvolutionCompanions(dto));
    batch.insertAllOnConflictUpdate(_db.itemNames, toItemNameCompanions(dto));
  }

  /// La efectividad de cada tipo atacante contra los tipos del Pokémon.
  /// Primero los tipos atacantes y sus nombres: la tabla de efectividad
  /// apunta a Types, y con el catálogo a medias podría faltar alguno.
  void _writeEfficacies(Batch batch, PokemonDetailDto dto) {
    batch.insertAllOnConflictUpdate(_db.types, toAttackingTypeCompanions(dto));
    batch.insertAllOnConflictUpdate(
      _db.typeNames,
      toAttackingTypeNameCompanions(dto),
    );
    batch.insertAllOnConflictUpdate(
      _db.typeEfficacies,
      toTypeEfficacyCompanions(dto),
    );
  }

  /// Los juegos de la forma (reemplazados) y sus nombres.
  void _writeGames(Batch batch, PokemonDetailDto dto) {
    final pokemonId = dto.pokemon.id;
    batch.deleteWhere(_db.pokemonGames, (t) => t.pokemonId.equals(pokemonId));
    batch.insertAll(_db.pokemonGames, toPokemonGameCompanions(dto));
    batch.insertAllOnConflictUpdate(_db.gameNames, toGameNameCompanions(dto));
  }

  /// Los movimientos de la forma (reemplazados). Antes, lo que esas filas
  /// necesitan por las claves foráneas: los tipos de los movimientos, los
  /// movimientos y los grupos de juegos, con sus nombres.
  void _writeMoves(Batch batch, PokemonDetailDto dto) {
    final pokemonId = dto.pokemon.id;

    batch.insertAllOnConflictUpdate(_db.types, toMoveTypeCompanions(dto));
    batch.insertAllOnConflictUpdate(
      _db.typeNames,
      toMoveTypeNameCompanions(dto),
    );
    batch.insertAllOnConflictUpdate(_db.moves, toMoveCompanions(dto));
    batch.insertAllOnConflictUpdate(_db.moveNames, toMoveNameCompanions(dto));
    batch.insertAllOnConflictUpdate(
      _db.versionGroups,
      toVersionGroupCompanions(dto),
    );
    batch.insertAllOnConflictUpdate(
      _db.versionGroupNames,
      toVersionGroupNameCompanions(dto),
    );

    batch.deleteWhere(_db.pokemonMoves, (t) => t.pokemonId.equals(pokemonId));
    // insertOrIgnore: si la API repite una fila igual, no rompe la
    // transacción.
    batch.insertAll(
      _db.pokemonMoves,
      toPokemonMoveCompanions(dto),
      mode: InsertMode.insertOrIgnore,
    );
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
