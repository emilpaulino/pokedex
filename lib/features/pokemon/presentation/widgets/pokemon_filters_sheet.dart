import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/app_language_provider.dart';
import '../../domain/entities/pokemon_type.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../providers/pokemon_filters_provider.dart';
import '../utils/formatters.dart';

/// Hoja inferior con el orden y los filtros por tipo y generación.
class PokemonFiltersSheet extends ConsumerWidget {
  const PokemonFiltersSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);
    final filters = ref.watch(pokemonFiltersProvider);
    final notifier = ref.read(pokemonFiltersProvider.notifier);

    // Tipos y generaciones guardados en la base (los llena el sync).
    final options = ref.watch(filterOptionsProvider).value;
    final types = options?.types ?? const <PokemonType>[];
    final generations = options?.generations ?? const <int>[];

    final sectionStyle = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.bold);

    // Mismo estilo que la hoja de juegos del detalle: título, botón de
    // cerrar arriba y el contenido desplazable debajo.
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtros y orden',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: filters.isActive ? notifier.clear : null,
                  child: const Text('Quitar todo'),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ordenar por', style: sectionStyle),
                  const SizedBox(height: 8),
                  SegmentedButton<PokemonSort>(
                    segments: const [
                      ButtonSegment(
                        value: PokemonSort.number,
                        label: Text('Número'),
                      ),
                      ButtonSegment(
                        value: PokemonSort.name,
                        label: Text('Nombre'),
                      ),
                      ButtonSegment(
                        value: PokemonSort.total,
                        label: Text('Total'),
                      ),
                    ],
                    selected: {filters.sort},
                    onSelectionChanged: (selection) =>
                        notifier.setSort(selection.first),
                  ),
                  const SizedBox(height: 20),
                  Text('Tipo', style: sectionStyle),
                  const SizedBox(height: 8),
                  if (types.isEmpty)
                    const _NoOptions()
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final type in types)
                          FilterChip(
                            avatar: CircleAvatar(
                              backgroundColor:
                                  pokemonTypeColors[type.name] ??
                                  cardFallbackColor,
                            ),
                            label: Text(
                              localizedName(type.names, type.name, language),
                            ),
                            selected: filters.typeId == type.id,
                            onSelected: (_) => notifier.toggleType(type.id),
                          ),
                      ],
                    ),
                  const SizedBox(height: 20),
                  Text('Generación', style: sectionStyle),
                  const SizedBox(height: 8),
                  if (generations.isEmpty)
                    const _NoOptions()
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final generation in generations)
                          FilterChip(
                            label: Text('Gen $generation'),
                            selected: filters.generationId == generation,
                            onSelected: (_) =>
                                notifier.toggleGeneration(generation),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Se muestra mientras la base no tiene tipos o generaciones guardados.
class _NoOptions extends StatelessWidget {
  const _NoOptions();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Aparecen cuando se descargue el catálogo.',
      style: TextStyle(color: secondaryTextColor),
    );
  }
}
