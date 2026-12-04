import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/localized_text.dart';
import '../dtos/pokemon_dto.dart';
import '../dtos/pokemon_detail_dto.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_type.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/type_efficacy.dart';
import '../../domain/usecases/calculate_matchups.dart';
import '../datasources/pokemon_local_data_source.dart';

PokemonSpeciesCompanion toSpeciesCompanion(
  PokemonSpeciesDto dto,
  DateTime syncedAt,
) {
  return PokemonSpeciesCompanion(
    id: Value(dto.id),
    name: Value(dto.name),
    displayName: Value(dto.displayName),
    nationalDexNumber: Value(
      dto.id,
    ), // en PokeAPI el id de la especie es su número
    generationId: Value(dto.generationId),
    updatedAt: Value(syncedAt),
  );
}

PokemonsCompanion toPokemonCompanion(PokemonDto dto, DateTime syncedAt) {
  final stats = dto.stats;
  return PokemonsCompanion(
    id: Value(dto.id),
    speciesId: Value(dto.species.id),
    name: Value(dto.name),
    isDefault: Value(dto.isDefault),
    height: Value(dto.height / 10), // decímetros → metros
    weight: Value(dto.weight / 10), // hectogramos → kilogramos
    artworkUrl: Value(dto.artworkUrl ?? ''),
    shinyArtworkUrl: Value(dto.shinyArtworkUrl),
    spriteUrl: Value(dto.spriteUrl),
    hp: Value(stats.hp),
    attack: Value(stats.attack),
    defense: Value(stats.defense),
    specialAttack: Value(stats.specialAttack),
    specialDefense: Value(stats.specialDefense),
    speed: Value(stats.speed),
    baseStatTotal: Value(_baseStatTotal(stats)),
    updatedAt: Value(syncedAt),
  );
}

/// Suma de las 6 estadísticas, o null si falta alguna.
int? _baseStatTotal(PokemonStatsDto stats) {
  final values = [
    stats.hp,
    stats.attack,
    stats.defense,
    stats.specialAttack,
    stats.specialDefense,
    stats.speed,
  ];
  if (values.contains(null)) return null;
  return values.fold<int>(0, (sum, value) => sum + value!);
}

List<TypesCompanion> toTypeCompanions(PokemonDto dto) {
  return dto.types
      .map((t) => TypesCompanion(id: Value(t.typeId), name: Value(t.typeName)))
      .toList();
}

List<PokemonTypesCompanion> toPokemonTypeCompanions(PokemonDto dto) {
  return dto.types
      .map(
        (t) => PokemonTypesCompanion(
          pokemonId: Value(dto.id),
          typeId: Value(t.typeId),
          slot: Value(t.slot),
        ),
      )
      .toList();
}

List<AbilitiesCompanion> toAbilityCompanions(PokemonDto dto) {
  return dto.abilities
      .map(
        (a) => AbilitiesCompanion(
          id: Value(a.abilityId),
          name: Value(a.abilityName),
        ),
      )
      .toList();
}

List<PokemonAbilitiesCompanion> toPokemonAbilityCompanions(PokemonDto dto) {
  return dto.abilities
      .map(
        (a) => PokemonAbilitiesCompanion(
          pokemonId: Value(dto.id),
          abilityId: Value(a.abilityId),
          isHidden: Value(a.isHidden),
        ),
      )
      .toList();
}

Pokemon toPokemonEntity(PokemonWithTypes data) {
  final row = data.pokemon;
  final species = data.species;
  return Pokemon(
    id: row.id,
    name: row.name,
    displayName: species.displayName,
    nationalDexNumber: species.nationalDexNumber,
    height: row.height,
    weight: row.weight,
    artworkUrl: row.artworkUrl,
    types: data.types.map(toPokemonTypeEntity).toList(),
  );
}

PokemonType toPokemonTypeEntity(WithNames<TypeRow> data) {
  return PokemonType(
    id: data.row.id,
    name: data.row.name,
    names: LocalizedText(data.names),
  );
}

Pokemon toPokemonEntityFromDto(PokemonDto dto) {
  return Pokemon(
    id: dto.id,
    name: dto.name,
    displayName: dto.species.displayName,
    // En PokeAPI el id de la especie es su número.
    nationalDexNumber: dto.species.id,
    height: dto.height / 10, // decímetros a metros
    weight: dto.weight / 10, // hectogramos a kilogramos
    artworkUrl: dto.artworkUrl ?? '',
    types: dto.types
        .map(
          (t) => PokemonType(
            id: t.typeId,
            name: t.typeName,
            names: LocalizedText(t.names),
          ),
        )
        .toList(),
  );
}

List<EggGroupsCompanion> toEggGroupCompanions(PokemonDetailDto dto) {
  return dto.eggGroups
      .map((g) => EggGroupsCompanion(id: Value(g.id), name: Value(g.name)))
      .toList();
}

List<SpeciesEggGroupsCompanion> toSpeciesEggGroupCompanions(
  PokemonDetailDto dto,
) {
  return dto.eggGroups
      .map(
        (g) => SpeciesEggGroupsCompanion(
          speciesId: Value(dto.pokemon.species.id),
          eggGroupId: Value(g.id),
        ),
      )
      .toList();
}

PokemonDetail toPokemonDetailFromDto(PokemonDetailDto dto) {
  final pokemon = dto.pokemon;
  final stats = pokemon.stats;

  final abilities = [
    for (final a in pokemon.abilities)
      PokemonAbility(
        name: a.abilityName,
        isHidden: a.isHidden,
        names: LocalizedText(a.names),
        descriptions: LocalizedText(
          dto.abilityDescriptions[a.abilityId] ?? const {},
        ),
      ),
  ];

  return PokemonDetail(
    pokemon: toPokemonEntityFromDto(pokemon),
    shinyArtworkUrl: pokemon.shinyArtworkUrl,
    spriteUrl: pokemon.spriteUrl,
    stats: PokemonStats(
      hp: stats.hp,
      attack: stats.attack,
      defense: stats.defense,
      specialAttack: stats.specialAttack,
      specialDefense: stats.specialDefense,
      speed: stats.speed,
      total: _baseStatTotal(stats),
    ),
    // Igual que en la base: primero las normales, después la oculta.
    abilities: [
      ...abilities.where((a) => !a.isHidden),
      ...abilities.where((a) => a.isHidden),
    ],
    eggGroups: [
      for (final g in dto.eggGroups)
        PokemonEggGroup(name: g.name, names: LocalizedText(g.names)),
    ],
    forms: [
      for (final f in dto.forms)
        PokemonForm(
          id: f.id,
          name: f.name,
          isDefault: f.isDefault,
          names: LocalizedText(f.names),
        ),
    ],
    evolutions: _evolutionsFromDto(dto),
    matchups: calculateMatchups(
      [for (final type in pokemon.types) type.typeId],
      [
        for (final e in dto.efficacies)
          TypeEfficacy(
            attackingType: PokemonType(
              id: e.attackingTypeId,
              name: e.attackingTypeName,
              names: LocalizedText(e.attackingTypeNames),
            ),
            defendingTypeId: e.defendingTypeId,
            damageFactor: e.damageFactor,
          ),
      ],
    ),
    games: [
      for (final g in dto.games)
        PokemonGame(name: g.name, names: LocalizedText(g.names)),
    ],
    moves: _movesFromDto(dto),
    versionGroups: [
      for (final g in dto.versionGroups)
        VersionGroup(
          id: g.id,
          name: g.name,
          order: g.order,
          names: LocalizedText(g.names),
        ),
    ]..sort((a, b) => a.order.compareTo(b.order)),
    isComplete: true,
  );
}

PokemonDetail toPokemonDetailFromRows(PokemonDetailRows rows) {
  final row = rows.pokemon;

  return PokemonDetail(
    pokemon: toPokemonEntity(PokemonWithTypes(row, rows.species, rows.types)),
    shinyArtworkUrl: row.shinyArtworkUrl,
    spriteUrl: row.spriteUrl,
    stats: PokemonStats(
      hp: row.hp,
      attack: row.attack,
      defense: row.defense,
      specialAttack: row.specialAttack,
      specialDefense: row.specialDefense,
      speed: row.speed,
      total: row.baseStatTotal,
    ),
    abilities: [
      for (final a in rows.abilities)
        PokemonAbility(
          name: a.ability.name,
          isHidden: a.isHidden,
          names: LocalizedText(a.names),
          descriptions: LocalizedText(a.descriptions),
        ),
    ],
    eggGroups: [
      for (final g in rows.eggGroups)
        PokemonEggGroup(name: g.row.name, names: LocalizedText(g.names)),
    ],
    forms: [
      for (final f in rows.forms)
        PokemonForm(
          id: f.row.id,
          name: f.row.name,
          isDefault: f.row.isDefault,
          names: LocalizedText(f.names),
        ),
    ],
    evolutions: _evolutionsFromRows(rows),
    matchups: calculateMatchups(
      [for (final type in rows.types) type.row.id],
      [
        for (final e in rows.efficacies)
          TypeEfficacy(
            attackingType: toPokemonTypeEntity(e.attackingType),
            defendingTypeId: e.row.defendingTypeId,
            damageFactor: e.row.damageFactor,
          ),
      ],
    ),
    games: [
      for (final g in rows.games)
        PokemonGame(name: g.row.gameName, names: LocalizedText(g.names)),
    ],
    moves: [
      for (final m in rows.moves)
        PokemonMove(
          name: m.move.name,
          names: LocalizedText(m.names),
          type: toPokemonTypeEntity(m.type),
          versionGroupId: m.row.versionGroupId,
          learnMethod: m.row.learnMethod,
          level: m.row.level,
        ),
    ],
    versionGroups: [
      for (final g in rows.versionGroups)
        VersionGroup(
          id: g.row.id,
          name: g.row.name,
          order: g.row.sortOrder,
          names: LocalizedText(g.names),
        ),
    ],
    isComplete: rows.isComplete,
  );
}

List<TypeNamesCompanion> toTypeNameCompanions(PokemonDto dto) {
  return [
    for (final type in dto.types)
      for (final entry in type.names.entries)
        TypeNamesCompanion(
          typeId: Value(type.typeId),
          languageCode: Value(entry.key),
          name: Value(entry.value),
        ),
  ];
}

List<AbilityNamesCompanion> toAbilityNameCompanions(PokemonDto dto) {
  return [
    for (final ability in dto.abilities)
      for (final entry in ability.names.entries)
        AbilityNamesCompanion(
          abilityId: Value(ability.abilityId),
          languageCode: Value(entry.key),
          name: Value(entry.value),
        ),
  ];
}

List<EggGroupNamesCompanion> toEggGroupNameCompanions(PokemonDetailDto dto) {
  return [
    for (final group in dto.eggGroups)
      for (final entry in group.names.entries)
        EggGroupNamesCompanion(
          eggGroupId: Value(group.id),
          languageCode: Value(entry.key),
          name: Value(entry.value),
        ),
  ];
}

List<PokemonFormNamesCompanion> toPokemonFormNameCompanions(PokemonDto dto) {
  return [
    for (final entry in dto.formNames.entries)
      PokemonFormNamesCompanion(
        pokemonId: Value(dto.id),
        languageCode: Value(entry.key),
        name: Value(entry.value),
      ),
  ];
}

/// Las evoluciones de la cadena que llegó de la API, ordenadas por la
/// especie a la que evolucionan (igual que desde la base).
List<PokemonEvolution> _evolutionsFromDto(PokemonDetailDto dto) {
  final names = {
    for (final s in dto.chain) s.species.id: s.species.displayName,
  };
  return [
    for (final s in dto.chain)
      if (s.evolvesFromId case final fromId?)
        PokemonEvolution(
          fromSpeciesId: fromId,
          fromName: names[fromId] ?? '',
          toSpeciesId: s.species.id,
          toName: s.species.displayName,
          trigger: s.evolution?.trigger ?? '',
          minLevel: s.evolution?.minLevel,
          minHappiness: s.evolution?.minHappiness,
          timeOfDay: s.evolution?.timeOfDay,
          item: s.evolution?.itemName,
          itemNames: LocalizedText(s.evolution?.itemNames ?? const {}),
        ),
  ]..sort((a, b) => a.toSpeciesId.compareTo(b.toSpeciesId));
}

/// Las evoluciones guardadas en la base, con los nombres de las especies de
/// la cadena.
List<PokemonEvolution> _evolutionsFromRows(PokemonDetailRows rows) {
  final names = {for (final s in rows.chainSpecies) s.id: s.displayName};
  return [
    for (final e in rows.evolutions)
      PokemonEvolution(
        fromSpeciesId: e.row.fromSpeciesId,
        fromName: names[e.row.fromSpeciesId] ?? '',
        toSpeciesId: e.row.toSpeciesId,
        toName: names[e.row.toSpeciesId] ?? '',
        trigger: e.row.trigger,
        minLevel: e.row.minLevel,
        minHappiness: e.row.minHappiness,
        timeOfDay: e.row.timeOfDay,
        item: e.row.item,
        itemNames: LocalizedText(e.names),
      ),
  ];
}

/// Una evolución por cada especie de la cadena que evoluciona de otra.
List<EvolutionsCompanion> toEvolutionCompanions(PokemonDetailDto dto) {
  return [
    for (final s in dto.chain)
      if (s.evolvesFromId case final fromId?)
        EvolutionsCompanion(
          fromSpeciesId: Value(fromId),
          toSpeciesId: Value(s.species.id),
          trigger: Value(s.evolution?.trigger ?? ''),
          minLevel: Value(s.evolution?.minLevel),
          item: Value(s.evolution?.itemName),
          minHappiness: Value(s.evolution?.minHappiness),
          timeOfDay: Value(s.evolution?.timeOfDay),
        ),
  ];
}

/// Los nombres de los objetos de las evoluciones, sin repetir.
List<ItemNamesCompanion> toItemNameCompanions(PokemonDetailDto dto) {
  final names = <String, ItemNamesCompanion>{};
  for (final s in dto.chain) {
    final evolution = s.evolution;
    final item = evolution?.itemName;
    if (evolution == null || item == null) continue;
    for (final entry in evolution.itemNames.entries) {
      names['$item:${entry.key}'] = ItemNamesCompanion(
        itemName: Value(item),
        languageCode: Value(entry.key),
        name: Value(entry.value),
      );
    }
  }
  return names.values.toList();
}

/// Los tipos atacantes de la tabla de efectividad, sin repetir.
List<TypesCompanion> toAttackingTypeCompanions(PokemonDetailDto dto) {
  final types = <int, TypesCompanion>{
    for (final e in dto.efficacies)
      e.attackingTypeId: TypesCompanion(
        id: Value(e.attackingTypeId),
        name: Value(e.attackingTypeName),
      ),
  };
  return types.values.toList();
}

/// Los nombres de los tipos atacantes, sin repetir.
List<TypeNamesCompanion> toAttackingTypeNameCompanions(PokemonDetailDto dto) {
  final names = <String, TypeNamesCompanion>{
    for (final e in dto.efficacies)
      for (final entry in e.attackingTypeNames.entries)
        '${e.attackingTypeId}:${entry.key}': TypeNamesCompanion(
          typeId: Value(e.attackingTypeId),
          languageCode: Value(entry.key),
          name: Value(entry.value),
        ),
  };
  return names.values.toList();
}

List<TypeEfficaciesCompanion> toTypeEfficacyCompanions(PokemonDetailDto dto) {
  return [
    for (final e in dto.efficacies)
      TypeEfficaciesCompanion(
        attackingTypeId: Value(e.attackingTypeId),
        defendingTypeId: Value(e.defendingTypeId),
        damageFactor: Value(e.damageFactor),
      ),
  ];
}

/// Los juegos de la forma, sin repetir.
List<PokemonGamesCompanion> toPokemonGameCompanions(PokemonDetailDto dto) {
  final games = <String, PokemonGamesCompanion>{
    for (final g in dto.games)
      g.name: PokemonGamesCompanion(
        pokemonId: Value(dto.pokemon.id),
        gameName: Value(g.name),
        versionId: Value(g.versionId),
      ),
  };
  return games.values.toList();
}

/// Los nombres de los juegos, sin repetir.
List<GameNamesCompanion> toGameNameCompanions(PokemonDetailDto dto) {
  final names = <String, GameNamesCompanion>{
    for (final g in dto.games)
      for (final entry in g.names.entries)
        '${g.name}:${entry.key}': GameNamesCompanion(
          gameName: Value(g.name),
          languageCode: Value(entry.key),
          name: Value(entry.value),
        ),
  };
  return names.values.toList();
}

/// Junta cada fila de movimientos con su movimiento (que llegó una sola vez).
List<PokemonMove> _movesFromDto(PokemonDetailDto dto) {
  final infos = {for (final m in dto.moveInfos) m.id: m};
  return [
    for (final row in dto.moves)
      if (infos[row.moveId] case final info?)
        PokemonMove(
          name: info.name,
          names: LocalizedText(info.names),
          type: PokemonType(
            id: info.typeId,
            name: info.typeName,
            names: LocalizedText(info.typeNames),
          ),
          versionGroupId: row.versionGroupId,
          learnMethod: row.learnMethod,
          level: row.level,
        ),
  ];
}

/// Los tipos de los movimientos, sin repetir (Moves apunta a Types).
List<TypesCompanion> toMoveTypeCompanions(PokemonDetailDto dto) {
  final types = <int, TypesCompanion>{
    for (final m in dto.moveInfos)
      m.typeId: TypesCompanion(id: Value(m.typeId), name: Value(m.typeName)),
  };
  return types.values.toList();
}

List<TypeNamesCompanion> toMoveTypeNameCompanions(PokemonDetailDto dto) {
  final names = <String, TypeNamesCompanion>{
    for (final m in dto.moveInfos)
      for (final entry in m.typeNames.entries)
        '${m.typeId}:${entry.key}': TypeNamesCompanion(
          typeId: Value(m.typeId),
          languageCode: Value(entry.key),
          name: Value(entry.value),
        ),
  };
  return names.values.toList();
}

List<MovesCompanion> toMoveCompanions(PokemonDetailDto dto) {
  return [
    for (final m in dto.moveInfos)
      MovesCompanion(
        id: Value(m.id),
        name: Value(m.name),
        typeId: Value(m.typeId),
      ),
  ];
}

List<MoveNamesCompanion> toMoveNameCompanions(PokemonDetailDto dto) {
  return [
    for (final m in dto.moveInfos)
      for (final entry in m.names.entries)
        MoveNamesCompanion(
          moveId: Value(m.id),
          languageCode: Value(entry.key),
          name: Value(entry.value),
        ),
  ];
}

List<VersionGroupsCompanion> toVersionGroupCompanions(PokemonDetailDto dto) {
  return [
    for (final g in dto.versionGroups)
      VersionGroupsCompanion(
        id: Value(g.id),
        name: Value(g.name),
        sortOrder: Value(g.order),
      ),
  ];
}

List<VersionGroupNamesCompanion> toVersionGroupNameCompanions(
  PokemonDetailDto dto,
) {
  return [
    for (final g in dto.versionGroups)
      for (final entry in g.names.entries)
        VersionGroupNamesCompanion(
          versionGroupId: Value(g.id),
          languageCode: Value(entry.key),
          name: Value(entry.value),
        ),
  ];
}

List<PokemonMovesCompanion> toPokemonMoveCompanions(PokemonDetailDto dto) {
  return [
    for (final m in dto.moves)
      PokemonMovesCompanion(
        pokemonId: Value(dto.pokemon.id),
        moveId: Value(m.moveId),
        versionGroupId: Value(m.versionGroupId),
        learnMethod: Value(m.learnMethod),
        level: Value(m.level),
      ),
  ];
}
