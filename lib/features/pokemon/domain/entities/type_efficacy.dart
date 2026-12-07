import 'pokemon_type.dart';

class TypeEfficacy {
  const TypeEfficacy({
    required this.attackingType,
    required this.defendingTypeId,
    required this.damageFactor,
  });

  final PokemonType attackingType;
  final int defendingTypeId;
  final int damageFactor;
}
