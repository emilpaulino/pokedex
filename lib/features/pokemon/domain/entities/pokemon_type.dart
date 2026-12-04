import '../../../../core/l10n/localized_text.dart';

class PokemonType {
  const PokemonType({
    required this.id,
    required this.name,
    this.names = const LocalizedText.empty(),
  });

  final int id;
  final String name;
  final LocalizedText names;
}
