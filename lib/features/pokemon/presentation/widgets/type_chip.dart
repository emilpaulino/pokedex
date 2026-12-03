import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../utils/formatters.dart';

/// El tipo de un Pokémon: un punto con su color y el nombre (no solo color).
class TypeChip extends StatelessWidget {
  const TypeChip({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final color = pokemonTypeColors[name] ?? cardFallbackColor;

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
            formatApiName(name),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: Colors.black87),
          ),
        ],
      ),
    );
  }
}