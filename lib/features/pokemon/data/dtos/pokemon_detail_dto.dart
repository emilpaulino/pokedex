import 'pokemon_dto.dart';

class PokemonDetailDto {
  const PokemonDetailDto({
    required this.pokemon,
    required this.abilityDescriptions,
    required this.eggGroups,
    required this.forms,
    required this.evolutionChainId,
    required this.chain,
    required this.efficacies,
    required this.games,
  });

  final PokemonDto pokemon;
  final Map<int, Map<String, String>> abilityDescriptions;
  final List<EggGroupDto> eggGroups;

  /// Todas las variedades de la especie, la normal primero (también la que
  /// se está mostrando).
  final List<PokemonFormDto> forms;

  /// El número de la cadena de evolución de la especie.
  final int? evolutionChainId;

  /// Las especies de la cadena, cada una con cómo evoluciona desde la
  /// anterior.
  final List<ChainSpeciesDto> chain;

  /// Cuánto daño le hace cada tipo atacante a cada uno de sus tipos.
  final List<TypeEfficacyDto> efficacies;

  /// Los juegos en que aparece, en orden de salida.
  final List<GameDto> games;

  factory PokemonDetailDto.fromJson(Map<String, dynamic> json) {
    final descriptions = <int, Map<String, String>>{};

    for (final item in json['pokemonabilities'] as List<dynamic>) {
      final ability =
          (item as Map<String, dynamic>)['ability'] as Map<String, dynamic>;
      descriptions[ability['id'] as int] = parseLocalizedNames(
        ability['abilityflavortexts'] as List<dynamic>?,
        field: 'flavor_text',
      );
    }

    final species = json['pokemonspecy'] as Map<String, dynamic>;
    final eggGroups = (species['pokemonegggroups'] as List<dynamic>)
        .map(
          (e) => EggGroupDto.fromJson(
            (e as Map<String, dynamic>)['egggroup'] as Map<String, dynamic>,
          ),
        )
        .toList();
    final forms = (species['pokemons'] as List<dynamic>)
        .map((e) => PokemonFormDto.fromJson(e as Map<String, dynamic>))
        .toList();

    final chainJson = species['evolutionchain'] as Map<String, dynamic>?;
    final chain = [
      for (final item
          in (chainJson?['pokemonspecies'] as List<dynamic>?) ?? const [])
        ChainSpeciesDto.fromJson(item as Map<String, dynamic>),
    ];

    // Una lista por cada tipo del Pokémon: lo que le hace cada tipo atacante.
    final efficacies = <TypeEfficacyDto>[];
    for (final item in json['typeEfficacies'] as List<dynamic>) {
      final type =
          (item as Map<String, dynamic>)['type'] as Map<String, dynamic>;
      for (final efficacy
          in type['TypeefficaciesByTargetTypeId'] as List<dynamic>) {
        efficacies.add(
          TypeEfficacyDto.fromJson(
            efficacy as Map<String, dynamic>,
            defendingTypeId: type['id'] as int,
          ),
        );
      }
    }

    // El id de la versión sigue el orden de salida de los juegos.
    final games = [
      for (final item in json['pokemongameindices'] as List<dynamic>)
        GameDto.fromJson(
          (item as Map<String, dynamic>)['version'] as Map<String, dynamic>,
        ),
    ]..sort((a, b) => a.versionId.compareTo(b.versionId));

    return PokemonDetailDto(
      pokemon: PokemonDto.fromJson(json),
      abilityDescriptions: descriptions,
      eggGroups: eggGroups,
      forms: forms,
      evolutionChainId: species['evolution_chain_id'] as int?,
      chain: chain,
      efficacies: efficacies,
      games: games,
    );
  }
}

class EggGroupDto {
  const EggGroupDto({
    required this.id,
    required this.name,
    required this.names,
  });

  final int id;
  final String name;
  final Map<String, String> names;

  factory EggGroupDto.fromJson(Map<String, dynamic> json) {
    return EggGroupDto(
      id: json['id'] as int,
      name: json['name'] as String,
      names: parseLocalizedNames(json['egggroupnames'] as List<dynamic>?),
    );
  }
}

/// Una variedad de la especie, con lo que necesita el selector de formas.
class PokemonFormDto {
  const PokemonFormDto({
    required this.id,
    required this.name,
    required this.isDefault,
    required this.names,
  });

  final int id;
  final String name; // nombre interno («vulpix-alola»)
  final bool isDefault;
  final Map<String, String> names;

  factory PokemonFormDto.fromJson(Map<String, dynamic> json) {
    return PokemonFormDto(
      id: json['id'] as int,
      name: json['name'] as String,
      isDefault: json['is_default'] as bool,
      names: parseFormNames(json['pokemonforms'] as List<dynamic>?),
    );
  }
}

/// Una especie de la cadena de evolución.
class ChainSpeciesDto {
  const ChainSpeciesDto({
    required this.species,
    required this.evolvesFromId,
    required this.evolution,
  });

  /// Sirve también para guardar la especie si todavía no está en la base.
  final PokemonSpeciesDto species;

  /// La especie de la que evoluciona (null en la primera de la cadena).
  final int? evolvesFromId;

  /// Cómo evoluciona desde la anterior (la forma principal, `is_default`).
  final EvolutionDto? evolution;

  factory ChainSpeciesDto.fromJson(Map<String, dynamic> json) {
    final evolutions = json['pokemonevolutions'] as List<dynamic>;
    return ChainSpeciesDto(
      species: PokemonSpeciesDto.fromJson(json),
      evolvesFromId: json['evolves_from_species_id'] as int?,
      evolution: evolutions.isEmpty
          ? null
          : EvolutionDto.fromJson(evolutions.first as Map<String, dynamic>),
    );
  }
}

/// La condición principal de una evolución.
class EvolutionDto {
  const EvolutionDto({
    required this.trigger,
    required this.minLevel,
    required this.minHappiness,
    required this.timeOfDay,
    required this.itemName,
    required this.itemNames,
  });

  final String trigger; // level-up, use-item, trade...
  final int? minLevel;
  final int? minHappiness;
  final String? timeOfDay; // day, night
  final String? itemName; // water-stone
  final Map<String, String> itemNames;

  factory EvolutionDto.fromJson(Map<String, dynamic> json) {
    final trigger = json['evolutiontrigger'] as Map<String, dynamic>?;
    final item = json['item'] as Map<String, dynamic>?;
    final time = json['time_of_day'] as String?;

    return EvolutionDto(
      trigger: (trigger?['name'] as String?) ?? '',
      minLevel: json['min_level'] as int?,
      minHappiness: json['min_happiness'] as int?,
      // La API manda "" cuando no importa la hora.
      timeOfDay: time == null || time.isEmpty ? null : time,
      itemName: item?['name'] as String?,
      itemNames: parseLocalizedNames(item?['itemnames'] as List<dynamic>?),
    );
  }
}

/// Cuánto daño (en %) le hace un tipo atacante a uno de los tipos del Pokémon.
class TypeEfficacyDto {
  const TypeEfficacyDto({
    required this.defendingTypeId,
    required this.damageFactor,
    required this.attackingTypeId,
    required this.attackingTypeName,
    required this.attackingTypeNames,
  });

  final int defendingTypeId;
  final int damageFactor; // 0, 50, 100 o 200
  final int attackingTypeId;
  final String attackingTypeName;
  final Map<String, String> attackingTypeNames;

  factory TypeEfficacyDto.fromJson(
    Map<String, dynamic> json, {
    required int defendingTypeId,
  }) {
    final type = json['type'] as Map<String, dynamic>;
    return TypeEfficacyDto(
      defendingTypeId: defendingTypeId,
      damageFactor: json['damage_factor'] as int,
      attackingTypeId: type['id'] as int,
      attackingTypeName: type['name'] as String,
      attackingTypeNames: parseLocalizedNames(
        type['typenames'] as List<dynamic>?,
      ),
    );
  }
}

/// Un juego (versión) en que aparece la forma.
class GameDto {
  const GameDto({
    required this.versionId,
    required this.name,
    required this.names,
  });

  final int versionId;
  final String name; // red
  final Map<String, String> names;

  factory GameDto.fromJson(Map<String, dynamic> json) {
    return GameDto(
      versionId: json['id'] as int,
      name: json['name'] as String,
      names: parseLocalizedNames(json['versionnames'] as List<dynamic>?),
    );
  }
}
