import 'pokemon_type.dart';

/// Una fila de la tabla de efectividad de tipos: cuánto daño (en %) le hace
/// un tipo atacante a un tipo defensor.
class TypeEfficacy {
  const TypeEfficacy({
    required this.attackingType,
    required this.defendingTypeId,
    required this.damageFactor,
  });

  final PokemonType attackingType;
  final int defendingTypeId;

  /// 0 (no le afecta), 50 (poco eficaz), 100 (normal) o 200 (muy eficaz).
  final int damageFactor;
}
