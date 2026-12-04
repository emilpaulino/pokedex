import '../../../../core/l10n/localized_text.dart';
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
    this.names = const LocalizedText.empty(),
    this.descriptions = const LocalizedText.empty(),
  });

  final String name;
  final bool isHidden;
  final LocalizedText names;
  final LocalizedText descriptions;
}

class PokemonEggGroup {
  const PokemonEggGroup({
    required this.name,
    this.names = const LocalizedText.empty(),
  });

  final String name;
  final LocalizedText names;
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
  final List<PokemonEggGroup> eggGroups;
  final bool isComplete;
}