import 'pokemon_dto.dart';

class PokemonDetailDto {
  const PokemonDetailDto({
    required this.pokemon,
    required this.abilityEffects,
    required this.eggGroups,
  });

  final PokemonDto pokemon;
  final Map<int, String> abilityEffects;
  final List<EggGroupDto> eggGroups;

  factory PokemonDetailDto.fromJson(Map<String, dynamic> json) {
    final effects = <int, String>{};
    for (final item in json['pokemonabilities'] as List<dynamic>) {
      final ability =
      (item as Map<String, dynamic>)['ability'] as Map<String, dynamic>;
      final texts = ability['abilityeffecttexts'] as List<dynamic>;
      if (texts.isNotEmpty) {
        effects[ability['id'] as int] =
        (texts.first as Map<String, dynamic>)['short_effect'] as String;
      }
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
      abilityEffects: effects,
      eggGroups: eggGroups,
    );
  }
}

class EggGroupDto {
  const EggGroupDto({required this.id, required this.name});

  final int id;
  final String name;

  factory EggGroupDto.fromJson(Map<String, dynamic> json) {
    return EggGroupDto(id: json['id'] as int, name: json['name'] as String);
  }
}