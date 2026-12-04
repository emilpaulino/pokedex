import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../app/widgets/connection_indicator.dart';
import '../../../../core/l10n/app_language_provider.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../providers/pokemon_detail_provider.dart';
import '../utils/formatters.dart';
import '../widgets/pokemon_image.dart';
import '../widgets/type_chip.dart';
import 'pokemon_card_page.dart';
import 'pokemon_moves_page.dart';

/// Largo máximo del efecto de una habilidad
const _maxEffectLength = 160;

class PokemonDetailPage extends ConsumerStatefulWidget {
  const PokemonDetailPage({super.key, required this.pokemonId, this.preview});

  /// La forma con la que se abrió el detalle (la de la tarjeta).
  final int pokemonId;

  /// Lo que ya se veía en la tarjeta. Solo sirve para mostrar la imagen y el
  /// nombre al instante (y animar la imagen) mientras llega el detalle.
  final Pokemon? preview;

  @override
  ConsumerState<PokemonDetailPage> createState() => _PokemonDetailPageState();
}

class _PokemonDetailPageState extends ConsumerState<PokemonDetailPage> {
  /// La forma elegida en el selector. Empieza en la de la tarjeta.
  late int _selectedId = widget.pokemonId;

  /// El detalle que se veía antes de elegir otra forma. Se sigue mostrando
  /// mientras llega el de la forma nueva, en vez de la pantalla de carga.
  PokemonDetail? _previous;

  void _selectForm(int id, PokemonDetail? current) {
    if (id == _selectedId) return;
    setState(() {
      _previous = current;
      _selectedId = id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(appLanguageProvider);
    final result = ref.watch(pokemonDetailProvider(_selectedId));

    // El detalle de la forma elegida; mientras carga, el de la anterior.
    final detail =
        result.value?.detail ?? (result.isLoading ? _previous : null);

    // Lo que llegó del detalle; mientras tanto, lo de la tarjeta.
    final pokemon = detail?.pokemon ?? widget.preview;

    // El nombre de la forma, solo si no es la normal.
    final form = detail?.currentForm;
    final formName = form == null || form.isDefault
        ? null
        : localizedName(form.names, form.name, language);

    void retry() => ref.invalidate(pokemonDetailProvider(_selectedId));

    return Scaffold(
      appBar: AppBar(
        title: Text(pokemon?.displayName ?? ''),
        actions: [
          // La forma que se está viendo. El detalle ya se descargó al
          // abrirlo, así que no se vuelve a pedir al marcarlo.
          if (detail != null) ...[
            IconButton(
              tooltip: 'Compartir Pokémon Card',
              icon: const Icon(Icons.share),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PokemonCardPage(detail: detail),
                ),
              ),
            ),
            FavoriteButton(pokemonId: detail.pokemon.id, downloadDetail: false),
          ],
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: ConnectionIndicator(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (pokemon != null)
            _Header(
              pokemon: pokemon,
              shinyUrl: detail?.shinyArtworkUrl,
              formName: formName,
              // Siempre la etiqueta de la tarjeta, para que la imagen vuelva
              // animada a la lista aunque se haya cambiado de forma.
              heroTag: PokemonImage.heroTagFor(widget.pokemonId),
            ),
          if (detail != null && detail.forms.length > 1) ...[
            const SizedBox(height: 16),
            _FormSelector(
              forms: detail.forms,
              selectedId: _selectedId,
              speciesName: detail.pokemon.displayName,
              onSelected: (id) => _selectForm(id, detail),
            ),
          ],
          const SizedBox(height: 16),
          // Barra fina mientras carga con algo ya visible (otra forma o
          // recarga al cambiar la conexión). Alto fijo: el contenido no salta.
          SizedBox(
            height: 4,
            child: result.isLoading && detail != null
                ? const LinearProgressIndicator()
                : null,
          ),
          const SizedBox(height: 16),
          if (detail != null)
            _Sections(detail: detail)
          else
            result.when(
              data: (_) => _Message(
                text:
                    'Este Pokémon no está guardado. '
                    'Conéctate a Internet para verlo.',
                onRetry: retry,
              ),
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

/// Lo que se muestra de una forma. La normal no tiene nombre propio, así que
/// se usa el de la especie.
String _formLabel(PokemonForm form, String speciesName, String language) {
  if (form.isDefault) return speciesName;
  return localizedName(form.names, form.name, language);
}

class _Header extends StatefulWidget {
  const _Header({
    required this.pokemon,
    required this.heroTag,
    this.shinyUrl,
    this.formName,
  });

  final Pokemon pokemon;
  final Object heroTag;
  final String? shinyUrl;

  /// Nombre de la forma («Forma de Alola»). Null en la forma normal.
  final String? formName;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  bool _showShiny = false;

  @override
  Widget build(BuildContext context) {
    final pokemon = widget.pokemon;
    final shinyUrl = widget.shinyUrl;
    final formName = widget.formName;
    final textTheme = Theme.of(context).textTheme;
    final url = _showShiny && shinyUrl != null ? shinyUrl : pokemon.artworkUrl;

    return Column(
      children: [
        Stack(
          children: [
            PokemonImage(url: url, size: 220, heroTag: widget.heroTag),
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
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        if (formName != null)
          Text(
            formName,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(color: Colors.black54),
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

/// Las formas de la especie como chips, con desplazamiento horizontal
/// (Pikachu tiene más de 15). Elegir una pide su detalle (RF-DET-08).
class _FormSelector extends ConsumerWidget {
  const _FormSelector({
    required this.forms,
    required this.selectedId,
    required this.speciesName,
    required this.onSelected,
  });

  final List<PokemonForm> forms;
  final int selectedId;
  final String speciesName;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: forms.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final form = forms[index];
          return ChoiceChip(
            label: Text(_formLabel(form, speciesName, language)),
            selected: form.id == selectedId,
            onSelected: (_) => onSelected(form.id),
          );
        },
      ),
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
        _Section(
          title: 'Evoluciones',
          child: _Evolutions(detail: detail),
        ),
        _Section(
          title: 'Debilidades y resistencias',
          child: _Matchups(matchups: detail.matchups),
        ),
        _Section(
          title: 'Juegos',
          child: _Games(games: detail.games, isComplete: detail.isComplete),
        ),
        _Section(
          title: 'Movimientos',
          child: _MovesButton(detail: detail),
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
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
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
  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
  });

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

/// La etiqueta «Oculta»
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

/// Altura, peso y grupos huevo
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
        _InfoRow(
          label: 'Altura',
          value: '${pokemon.height.toStringAsFixed(1)} m',
        ),
        _InfoRow(
          label: 'Peso',
          value: '${pokemon.weight.toStringAsFixed(1)} kg',
        ),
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
              'Falta descargar el detalle de este Pokémon (descripciones, '
              'grupos huevo, evoluciones, debilidades y juegos). Se completa '
              'al abrirlo con Internet.',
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

/// Texto gris para una sección sin datos.
class _EmptySection extends StatelessWidget {
  const _EmptySection(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: Colors.grey));
  }
}

/// La cadena de evolución, una fila por evolución
class _Evolutions extends ConsumerWidget {
  const _Evolutions({required this.detail});

  final PokemonDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);
    final evolutions = detail.evolutions;

    if (evolutions.isEmpty) {
      return _EmptySection(
        detail.isComplete
            ? 'No evoluciona.'
            : 'Se descarga al abrirlo con Internet.',
      );
    }

    // El id de la especie es su número de Pokédex.
    final currentSpecies = detail.pokemon.nationalDexNumber;

    return Column(
      children: [
        for (final evolution in evolutions)
          _EvolutionRow(
            evolution: evolution,
            condition: _describeEvolution(evolution, language),
            // No se abre otra vez el Pokémon que ya se está viendo.
            onTap: evolution.toSpeciesId == currentSpecies
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PokemonDetailPage(pokemonId: evolution.toSpeciesId),
                    ),
                  ),
          ),
      ],
    );
  }
}

class _EvolutionRow extends StatelessWidget {
  const _EvolutionRow({
    required this.evolution,
    required this.condition,
    required this.onTap,
  });

  final PokemonEvolution evolution;
  final String condition;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${evolution.fromName} → ${evolution.toName}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    condition,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

/// La condición principal de una evolución en palabras: «Nivel 16»,
/// «Piedra Agua», «Amistad alta · De día», «Intercambio».
String _describeEvolution(PokemonEvolution evolution, String language) {
  final parts = <String>[];

  switch (evolution.trigger) {
    case 'level-up':
      if (evolution.minLevel case final level?) parts.add('Nivel $level');
      if (evolution.minHappiness != null) parts.add('Amistad alta');
      if (evolution.timeOfDay == 'day') parts.add('De día');
      if (evolution.timeOfDay == 'night') parts.add('De noche');
      if (parts.isEmpty) parts.add('Subir de nivel');
    case 'use-item':
      if (evolution.item case final item?) {
        parts.add(localizedName(evolution.itemNames, item, language));
      } else {
        parts.add('Usar un objeto');
      }
    case 'trade':
      parts.add('Intercambio');
    default:
      parts.add(
        evolution.trigger.isEmpty
            ? 'Condición especial'
            : formatApiName(evolution.trigger),
      );
  }

  return parts.join(' · ');
}

/// Debilidades, resistencias e inmunidades agrupadas por multiplicador, con
/// texto y no solo color (RF-DET-06, RNF-ACC-05).
class _Matchups extends StatelessWidget {
  const _Matchups({required this.matchups});

  final List<PokemonMatchup>? matchups;

  static const _groups = [
    (4.0, 'Muy débil (×4)'),
    (2.0, 'Débil (×2)'),
    (0.5, 'Resistente (×0.5)'),
    (0.25, 'Muy resistente (×0.25)'),
    (0.0, 'Inmune (×0)'),
  ];

  @override
  Widget build(BuildContext context) {
    final matchups = this.matchups;
    if (matchups == null) {
      return const _EmptySection('Se descarga al abrirlo con Internet.');
    }

    final groups = [
      for (final (multiplier, label) in _groups)
        (
          label,
          [
            for (final m in matchups)
              if (m.multiplier == multiplier) m.attackingType,
          ],
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, types) in groups)
          if (types.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final type in types) TypeChip(type: type)],
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// Los juegos en que aparece la forma (RF-DET-10).
class _Games extends ConsumerWidget {
  const _Games({required this.games, required this.isComplete});

  final List<PokemonGame> games;
  final bool isComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);

    if (games.isEmpty) {
      return _EmptySection(
        isComplete
            ? 'No aparece en ningún juego registrado.'
            : 'Se descarga al abrirlo con Internet.',
      );
    }

    // Un Set quita los nombres repetidos (Rojo y Rojo japonés) y mantiene el
    // orden de salida.
    final names = {
      for (final game in games) localizedName(game.names, game.name, language),
    };

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final name in names)
          Chip(label: Text(name), visualDensity: VisualDensity.compact),
      ],
    );
  }
}

/// Los movimientos van en su propia página: pueden ser cientos y ahí la
/// lista es virtualizada (solo se construyen las filas visibles).
class _MovesButton extends StatelessWidget {
  const _MovesButton({required this.detail});

  final PokemonDetail detail;

  @override
  Widget build(BuildContext context) {
    if (detail.moves.isEmpty) {
      return _EmptySection(
        detail.isComplete
            ? 'No aprende movimientos registrados.'
            : 'Se descarga al abrirlo con Internet.',
      );
    }

    return OutlinedButton.icon(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(
          // La forma que se está viendo: cada forma tiene sus movimientos.
          builder: (_) => PokemonMovesPage(pokemonId: detail.pokemon.id),
        ),
      ),
      icon: const Icon(Icons.flash_on),
      label: const Text('Ver movimientos'),
    );
  }
}
