import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/app_language_provider.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../utils/formatters.dart';
import 'pokemon_image.dart';
import 'type_chip.dart';

/// La «Pokémon Card» (RF-COM-01): número, nombre, forma, tipos, imagen y
/// estadísticas en una tarjeta de ancho fijo, pensada para convertirse en
/// imagen y compartirse.
class PokemonShareCard extends ConsumerWidget {
  const PokemonShareCard({super.key, required this.detail});

  /// Ancho fijo: la imagen sale igual en cualquier teléfono.
  static const width = 320.0;

  final PokemonDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);
    final pokemon = detail.pokemon;
    final color =
        pokemonTypeColors[pokemon.primaryType?.name] ?? cardFallbackColor;
    final textTheme = Theme.of(context).textTheme;
    final form = detail.currentForm;
    final stats = detail.stats;

    final rows = [
      ('PS', stats.hp),
      ('Ataque', stats.attack),
      ('Defensa', stats.defense),
      ('At. esp.', stats.specialAttack),
      ('Def. esp.', stats.specialDefense),
      ('Velocidad', stats.speed),
    ];

    // Es una imagen de tamaño fijo para compartir: no sigue la letra del
    // teléfono, así sale igual para todos y no se corta.
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: width,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.45), Colors.white],
          ),
          border: Border.all(color: color, width: 3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  formatDexNumber(pokemon.nationalDexNumber),
                  style: textTheme.titleMedium?.copyWith(
                    color: Colors.black54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.catching_pokemon, color: Colors.black38),
              ],
            ),
            Text(
              pokemon.displayName,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (form != null && !form.isDefault)
              Text(
                localizedName(form.names, form.name, language),
                style: textTheme.titleSmall?.copyWith(color: Colors.black54),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final type in pokemon.types) TypeChip(type: type),
              ],
            ),
            Center(child: PokemonImage(url: pokemon.artworkUrl, size: 180)),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(width: 72, child: Text(label)),
                    SizedBox(
                      width: 32,
                      child: Text(
                        value?.toString() ?? '—',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: value == null ? 0 : value / PokemonStats.max,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                        color: color,
                        backgroundColor: color.withValues(alpha: 0.2),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  stats.total?.toString() ?? '—',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
