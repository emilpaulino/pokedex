import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/app_language_provider.dart';
import '../../domain/entities/pokemon_type.dart';
import '../utils/formatters.dart';

class TypeChip extends ConsumerWidget {
  const TypeChip({super.key, required this.type});

  final PokemonType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);

    // El color se busca por el nombre interno («fire»), que no cambia con el
    // idioma. El nombre traducido solo se usa para mostrar.
    final color = pokemonTypeColors[type.name] ?? cardFallbackColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            localizedName(type.names, type.name, language),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: Colors.black87),
          ),
        ],
      ),
    );
  }
}
