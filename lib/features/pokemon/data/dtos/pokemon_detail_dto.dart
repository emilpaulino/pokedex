import 'pokemon_dto.dart';

class PokemonDetailDto {
  const PokemonDetailDto({
    required this.pokemon,
    required this.abilityDescriptions,
    required this.eggGroups,
  });

  final PokemonDto pokemon;
  final Map<int, Map<String, String>> abilityDescriptions;
  final List<EggGroupDto> eggGroups;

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

    return PokemonDetailDto(
      pokemon: PokemonDto.fromJson(json),
      abilityDescriptions: descriptions,
      eggGroups: eggGroups,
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