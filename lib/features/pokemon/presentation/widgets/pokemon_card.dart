import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_language_provider.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/entities/pokemon.dart';
import '../utils/formatters.dart';
import 'pokemon_image.dart';
import 'type_chip.dart';

const _imageSize = 96.0;

class PokemonCard extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);
    final textTheme = Theme.of(context).textTheme;
    final number = formatDexNumber(pokemon.nationalDexNumber);
    final typeNames = pokemon.types
        .map((t) => localizedName(t.names, t.name, language))
        .join(', ');

    return Stack(
      children: [
        Semantics(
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
                // A la derecha queda un carril para el corazón, así no se
                // monta encima de la imagen.
                padding: const EdgeInsets.fromLTRB(16, 12, 44, 12),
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
                            maxLines: 2,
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
                                TypeChip(type: type),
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
        ),
        // Fuera del InkWell: tocar el corazón no abre el detalle.
        Positioned(
          top: 4,
          right: 0,
          child: FavoriteButton(pokemonId: pokemon.id),
        ),
      ],
    );
  }
}
