import '../../../../core/l10n/localized_text.dart';
import 'pokemon.dart';
import 'pokemon_type.dart';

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

/// Una evolución de la cadena: de qué especie a cuál y con qué condición
/// principal (RF-DET-04).
class PokemonEvolution {
  const PokemonEvolution({
    required this.fromSpeciesId,
    required this.fromName,
    required this.toSpeciesId,
    required this.toName,
    required this.trigger,
    this.minLevel,
    this.minHappiness,
    this.timeOfDay,
    this.item,
    this.itemNames = const LocalizedText.empty(),
  });

  final int fromSpeciesId;
  final String fromName;

  /// El id de la especie es también el de su forma normal: con él se abre
  /// su detalle.
  final int toSpeciesId;
  final String toName;

  /// Cómo evoluciona según PokeAPI: level-up, use-item, trade...
  final String trigger;
  final int? minLevel;
  final int? minHappiness;

  /// «day» o «night»; null si no importa la hora.
  final String? timeOfDay;

  /// Nombre interno del objeto («water-stone»).
  final String? item;

  /// Nombre del objeto en cada idioma («Piedra Agua», «Water Stone»).
  final LocalizedText itemNames;
}

/// Cuánto daño le hace un tipo atacante a este Pokémon: ×4, ×2, ×0.5, ×0.25
/// o ×0 (RF-DET-06).
class PokemonMatchup {
  const PokemonMatchup({required this.attackingType, required this.multiplier});

  final PokemonType attackingType;
  final double multiplier;
}

/// Un juego en que aparece la forma (RF-DET-10).
class PokemonGame {
  const PokemonGame({
    required this.name,
    this.names = const LocalizedText.empty(),
  });

  /// Nombre interno de la API («red»).
  final String name;

  /// Nombre en cada idioma («Rojo», «Red»).
  final LocalizedText names;
}

/// Un movimiento que aprende la forma en un grupo de juegos (RF-DET-05).
class PokemonMove {
  const PokemonMove({
    required this.name,
    required this.type,
    required this.versionGroupId,
    required this.learnMethod,
    required this.level,
    this.names = const LocalizedText.empty(),
  });

  /// Nombre interno de la API («tackle»).
  final String name;

  /// Nombre en cada idioma («Placaje», «Tackle»).
  final LocalizedText names;
  final PokemonType type;
  final int versionGroupId;

  /// level-up, machine, tutor o egg.
  final String learnMethod;

  /// Nivel al que lo aprende; 0 si no es por nivel.
  final int level;
}

/// Un grupo de juegos («Rojo / Azul»): los movimientos cambian por grupo.
class VersionGroup {
  const VersionGroup({
    required this.id,
    required this.name,
    required this.order,
    this.names = const LocalizedText.empty(),
  });

  final int id;

  /// Nombre interno de la API («red-blue»).
  final String name;

  /// Orden de salida: el mayor es el más reciente.
  final int order;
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
    required this.evolutions,
    required this.matchups,
    required this.games,
    required this.moves,
    required this.versionGroups,
    required this.isComplete,
  });

  final Pokemon pokemon;
  final String? shinyArtworkUrl;
  final String? spriteUrl;
  final PokemonStats stats;
  final List<PokemonAbility> abilities;
  final List<PokemonEggGroup> eggGroups;
  final List<PokemonForm> forms;

  /// Las evoluciones de su cadena. Vacía si no evoluciona o si la cadena
  /// todavía no se descargó.
  final List<PokemonEvolution> evolutions;

  /// Debilidades y resistencias. Null si falta la tabla de efectividad.
  final List<PokemonMatchup>? matchups;

  /// Los juegos en que aparece, en orden de salida.
  final List<PokemonGame> games;

  /// Todos sus movimientos, de todos los grupos de juegos.
  final List<PokemonMove> moves;

  /// Los grupos de juegos en que aprende movimientos, del más antiguo al más
  /// reciente.
  final List<VersionGroup> versionGroups;
  final bool isComplete;
  PokemonForm? get currentForm =>
      forms.where((form) => form.id == pokemon.id).firstOrNull;
}
