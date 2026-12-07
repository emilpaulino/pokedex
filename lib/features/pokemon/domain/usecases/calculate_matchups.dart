import '../entities/pokemon_detail.dart';
import '../entities/pokemon_type.dart';
import '../entities/type_efficacy.dart';


List<PokemonMatchup>? calculateMatchups(
  List<int> defendingTypeIds,
  List<TypeEfficacy> efficacies,
) {
  if (defendingTypeIds.isEmpty) return null;
  for (final typeId in defendingTypeIds) {
    if (!efficacies.any((e) => e.defendingTypeId == typeId)) return null;
  }

  final multipliers = <int, double>{};
  final attackingTypes = <int, PokemonType>{};
  for (final efficacy in efficacies) {
    if (!defendingTypeIds.contains(efficacy.defendingTypeId)) continue;
    final id = efficacy.attackingType.id;
    attackingTypes[id] = efficacy.attackingType;
    multipliers[id] = (multipliers[id] ?? 1) * efficacy.damageFactor / 100;
  }

  return [
    for (final entry in multipliers.entries)
      if (entry.value != 1)
        PokemonMatchup(
          attackingType: attackingTypes[entry.key]!,
          multiplier: entry.value,
        ),
  ]..sort((a, b) {
    final byMultiplier = b.multiplier.compareTo(a.multiplier);
    if (byMultiplier != 0) return byMultiplier;
    return a.attackingType.id.compareTo(b.attackingType.id);
  });
}
