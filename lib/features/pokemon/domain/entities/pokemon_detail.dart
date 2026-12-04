import '../../../../core/l10n/localized_text.dart';
import 'pokemon.dart';

/// Las 6 estadísticas base y su total. Pueden faltar en algunas formas.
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

/// Una habilidad del Pokémon.
class PokemonAbility {
  const PokemonAbility({
    required this.name,
    required this.isHidden,
    this.names = const LocalizedText.empty(),
    this.descriptions = const LocalizedText.empty(),
  });

  /// Nombre interno de la API («solar-power»).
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

class PokemonForm {
  const PokemonForm({
    required this.id,
    required this.name,
    required this.isDefault,
    this.names = const LocalizedText.empty(),
  });

  final int id;
  final String name;
  final bool isDefault;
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
    required this.forms,
    required this.isComplete,
  });

  final Pokemon pokemon;
  final String? shinyArtworkUrl;
  final String? spriteUrl;
  final PokemonStats stats;
  final List<PokemonAbility> abilities;
  final List<PokemonEggGroup> eggGroups;
  final List<PokemonForm> forms;
  final bool isComplete;
  PokemonForm? get currentForm =>
      forms.where((form) => form.id == pokemon.id).firstOrNull;
}
