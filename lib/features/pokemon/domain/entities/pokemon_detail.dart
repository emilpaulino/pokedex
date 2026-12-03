import 'pokemon.dart';

class PokemonStats {
  const PokemonStats({
    this.hp,
    this.attack,
    this.defense,
    this.specialAttack,
    this.specialDefense,
    this.speed,
    this.total,
  });

  /// El valor más alto que puede tener una estadística base en los juegos.
  /// Sirve para calcular el porcentaje de cada barra.
  static const max = 255;

  final int? hp;
  final int? attack;
  final int? defense;
  final int? specialAttack;
  final int? specialDefense;
  final int? speed;
  final int? total;
}

class PokemonAbility {
  const PokemonAbility({
    required this.name,
    required this.isHidden,
    this.effect,
  });

  final String name;
  final bool isHidden;
  final String? effect;
}

class PokemonDetail {
  const PokemonDetail({
    required this.pokemon,
    required this.shinyArtworkUrl,
    required this.spriteUrl,
    required this.stats,
    required this.abilities,
    required this.eggGroups,
    required this.isComplete,
  });


  final Pokemon pokemon;
  final String? shinyArtworkUrl;
  final String? spriteUrl;
  final PokemonStats stats;
  final List<PokemonAbility> abilities;
  final List<String> eggGroups;

  /// Si ya se descargó el detalle (efectos y egg groups). Sin Internet, un
  /// Pokémon que nunca se abrió solo tiene lo que guardó el catálogo.
  final bool isComplete;
}