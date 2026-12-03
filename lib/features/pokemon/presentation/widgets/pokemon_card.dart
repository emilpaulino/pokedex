import 'package:flutter/material.dart';

import '../../domain/entities/pokemon.dart';
import '../utils/formatters.dart';
import 'pokemon_image.dart';
import 'type_chip.dart';

const _imageSize = 96.0;

class PokemonCard extends StatelessWidget {
  const PokemonCard({
    super.key,
    required this.pokemon,
    required this.color,
    this.onTap,
  });

  final Pokemon pokemon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final number = formatDexNumber(pokemon.nationalDexNumber);
    final typeNames = pokemon.types.map((t) => formatApiName(t.name)).join(', ');

    return Semantics(
      button: onTap != null,
      label: '${pokemon.displayName}, número $number, tipo $typeNames',
      // Material + InkWell: el fondo con color y el efecto al tocar encima.
      child: Material(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 110),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Datos del pokemon
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        number,
                        style: textTheme.labelMedium?.copyWith(
                          color: Colors.black54,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        pokemon.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final type in pokemon.types)
                            TypeChip(name: type.name),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Imagen del pokemon
                PokemonImage(
                  url: pokemon.artworkUrl,
                  size: _imageSize,
                  heroTag: PokemonImage.heroTagFor(pokemon.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}