import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../app/widgets/connection_indicator.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../providers/pokemon_detail_provider.dart';
import '../utils/formatters.dart';
import '../widgets/pokemon_image.dart';
import '../widgets/type_chip.dart';
import '../../../../core/l10n/app_language_provider.dart';

/// Largo máximo del efecto de una habilidad
const _maxEffectLength = 160;

class PokemonDetailPage extends ConsumerWidget {
  const PokemonDetailPage({super.key, required this.pokemonId, this.preview});

  final int pokemonId;

  /// Lo que ya se veía en la tarjeta. Solo sirve para mostrar la imagen y el
  /// nombre al instante (y animar la imagen) mientras llega el detalle.
  final Pokemon? preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(pokemonDetailProvider(pokemonId));
    final detail = result.value?.detail;

    // Lo que llegó del detalle; mientras tanto, lo de la tarjeta.
    final pokemon = detail?.pokemon ?? preview;

    void retry() => ref.invalidate(pokemonDetailProvider(pokemonId));

    return Scaffold(
      appBar: AppBar(
        title: Text(pokemon?.displayName ?? ''),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ConnectionIndicator(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (pokemon != null)
            _Header(pokemon: pokemon, shinyUrl: detail?.shinyArtworkUrl),
          const SizedBox(height: 24),
          result.when(
            skipLoadingOnReload: true,
            data: (data) {
              final detail = data.detail;
              if (detail == null) {
                return _Message(
                  text:
                  'Este Pokémon no está guardado. '
                      'Conéctate a Internet para verlo.',
                  onRetry: retry,
                );
              }
              return _Sections(detail: detail);
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => _Message(
              text: 'No se pudo leer el detalle guardado.',
              onRetry: retry,
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatefulWidget {
  const _Header({required this.pokemon, this.shinyUrl});
  final Pokemon pokemon;
  final String? shinyUrl;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  bool _showShiny = false;

  @override
  Widget build(BuildContext context) {
    final pokemon = widget.pokemon;
    final shinyUrl = widget.shinyUrl;
    final textTheme = Theme.of(context).textTheme;
    final url = _showShiny && shinyUrl != null ? shinyUrl : pokemon.artworkUrl;

    return Column(
      children: [
        Stack(
          children: [
            PokemonImage(
              url: url,
              size: 220,
              heroTag: PokemonImage.heroTagFor(pokemon.id),
            ),
            if (shinyUrl != null)
              Positioned(
                right: 0,
                top: 0,
                child: IconButton.filledTonal(
                  tooltip: _showShiny ? 'Ver normal' : 'Ver shiny',
                  isSelected: _showShiny,
                  onPressed: () => setState(() => _showShiny = !_showShiny),
                  icon: const Icon(Icons.auto_awesome_outlined),
                  selectedIcon: const Icon(Icons.auto_awesome),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          formatDexNumber(pokemon.nationalDexNumber),
          style: textTheme.titleMedium?.copyWith(
            color: Colors.black54,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          pokemon.displayName,
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [for (final type in pokemon.types) TypeChip(type: type)],
        ),
      ],
    );
  }
}

/// Todas las secciones del detalle.
class _Sections extends StatelessWidget {
  const _Sections({required this.detail});

  final PokemonDetail detail;

  @override
  Widget build(BuildContext context) {
    final color =
        pokemonTypeColors[detail.pokemon.primaryType?.name] ??
            cardFallbackColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!detail.isComplete) ...[
          const _MissingDetailBanner(),
          const SizedBox(height: 20),
        ],
        _Section(
          title: 'Estadísticas',
          child: _Stats(stats: detail.stats, color: color),
        ),
        _Section(
          title: 'Habilidades',
          child: _Abilities(
            abilities: detail.abilities,
            isComplete: detail.isComplete,
          ),
        ),
        _Section(
          title: 'Datos',
          child: _Info(detail: detail),
        ),
      ],
    );
  }
}

/// Título de una sección y su contenido.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Las 6 estadísticas con valor, barra y porcentaje, y el total
class _Stats extends StatelessWidget {
  const _Stats({required this.stats, required this.color});

  final PokemonStats stats;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('PS', stats.hp),
      ('Ataque', stats.attack),
      ('Defensa', stats.defense),
      ('Ataque esp.', stats.specialAttack),
      ('Defensa esp.', stats.specialDefense),
      ('Velocidad', stats.speed),
    ];

    return Column(
      children: [
        for (final (label, value) in rows)
          _StatRow(label: label, value: value, color: color),
        const Divider(height: 24),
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
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value, required this.color});

  final String label;
  final int? value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    final fraction = value == null ? 0.0 : value / PokemonStats.max;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text(label)),
          SizedBox(
            width: 36,
            child: Text(
              value?.toString() ?? '—',
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: color,
              backgroundColor: color.withValues(alpha: 0.2),
            ),
          ),
          SizedBox(
            width: 48,
            child: Text(
              value == null ? '' : '${(fraction * 100).round()} %',
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

/// Habilidades con Oculta y su efecto resumido
class _Abilities extends ConsumerWidget {
  const _Abilities({required this.abilities, required this.isComplete});

  final List<PokemonAbility> abilities;
  final bool isComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final ability in abilities)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      localizedName(ability.names, ability.name, language),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (ability.isHidden) ...[
                      const SizedBox(width: 8),
                      const _HiddenLabel(),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                if (ability.descriptions.of(language) case final effect?)
                  Text(_summarize(effect))
                else if (isComplete)
                  const Text(
                    'Sin descripción.',
                    style: TextStyle(color: Colors.grey),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// La etiqueta Oculta
class _HiddenLabel extends StatelessWidget {
  const _HiddenLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('Oculta', style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

/// Altura, peso y egg groups
class _Info extends ConsumerWidget {
  const _Info({required this.detail});

  final PokemonDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);
    final pokemon = detail.pokemon;
    final eggGroups = detail.eggGroups.isEmpty
        ? '—'
        : detail.eggGroups
        .map((g) => localizedName(g.names, g.name, language))
        .join(', ');

    return Column(
      children: [
        _InfoRow(label: 'Altura', value: '${pokemon.height.toStringAsFixed(1)} m'),
        _InfoRow(label: 'Peso', value: '${pokemon.weight.toStringAsFixed(1)} kg'),
        _InfoRow(label: 'Grupos huevo', value: eggGroups),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso de que, sin Internet, falta el detalle de este Pokémon
class _MissingDetailBanner extends StatelessWidget {
  const _MissingDetailBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Falta descargar el detalle de este Pokémon (efectos de '
                  'habilidades y egg groups). Se completa al abrirlo con Internet.',
            ),
          ),
        ],
      ),
    );
  }
}

/// Mensaje con el botón Reintentar
class _Message extends StatelessWidget {
  const _Message({required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(text, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }
}

/// El efecto en una sola línea de texto y con 160 caracteres como máximo
String _summarize(String text) {
  final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.length <= _maxEffectLength) return clean;
  return '${clean.substring(0, _maxEffectLength - 1).trimRight()}…';
}