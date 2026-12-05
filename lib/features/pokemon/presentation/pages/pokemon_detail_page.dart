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
import '../widgets/pokemon_moves_view.dart';
import '../widgets/type_chip.dart';
import 'pokemon_card_page.dart';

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
        // En el detalle el nombre va a la izquierda, junto a la flecha.
        centerTitle: false,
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
      body: _buildBody(
        context: context,
        pokemon: pokemon,
        detail: detail,
        formName: formName,
        isLoading: result.isLoading,
        noDetail: result.when(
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
      ),
    );
  }

  /// El encabezado (imagen, nombre, tipos, formas) se desplaza hacia arriba y
  /// las pestañas quedan fijas debajo de la barra. Cada pestaña tiene poco
  /// contenido en vez de una sola columna muy larga.
  Widget _buildBody({
    required BuildContext context,
    required Pokemon? pokemon,
    required PokemonDetail? detail,
    required String? formName,
    required bool isLoading,
    required Widget noDetail,
  }) {
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        children: [
          if (pokemon != null)
            _Header(
              pokemon: pokemon,
              shinyUrl: detail?.shinyArtworkUrl,
              formName: formName,
              // Siempre la etiqueta de la tarjeta, para que la imagen vuelva
              // animada a la lista aunque se haya cambiado de forma.
              heroTag: PokemonImage.heroTagFor(widget.pokemonId),
              formSelector: detail != null && detail.forms.length > 1
                  ? _FormSelector(
                      forms: detail.forms,
                      selectedId: _selectedId,
                      speciesName: detail.pokemon.displayName,
                      onSelected: (id) => _selectForm(id, detail),
                    )
                  : null,
            ),
          const SizedBox(height: 8),
          // Barra fina mientras carga con algo ya visible (otra forma o
          // recarga al cambiar la conexión). Alto fijo: el contenido no salta.
          SizedBox(
            height: 4,
            child: isLoading && detail != null
                ? const LinearProgressIndicator()
                : null,
          ),
        ],
      ),
    );

    if (detail == null) {
      return ListView(
        children: [
          header,
          const SizedBox(height: 24),
          Padding(padding: const EdgeInsets.all(20), child: noDetail),
        ],
      );
    }

    final color =
        pokemonTypeColors[detail.pokemon.primaryType?.name] ??
        cardFallbackColor;

    return DefaultTabController(
      length: 4,
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverToBoxAdapter(child: header),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabBarHeader(
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                // Colores neutros: el color del tipo (por ejemplo, el verde
                // claro de Planta) no tiene contraste suficiente para texto.
                labelColor: Colors.black87,
                unselectedLabelColor: secondaryTextColor,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                indicatorColor: Colors.black87,
                indicatorSize: TabBarIndicatorSize.label,
                dividerColor: Colors.black12,
                tabs: const [
                  Tab(text: 'Info'),
                  Tab(text: 'Estadísticas'),
                  Tab(text: 'Evoluciones'),
                  Tab(text: 'Movimientos'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          children: [
            _TabList(
              key: const PageStorageKey('info'),
              children: [
                if (!detail.isComplete) ...[
                  const _MissingDetailBanner(),
                  const SizedBox(height: 20),
                ],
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
                  title: 'Juegos',
                  child: _Games(
                    games: detail.games,
                    isComplete: detail.isComplete,
                  ),
                ),
              ],
            ),
            _TabList(
              key: const PageStorageKey('stats'),
              children: [
                _Section(
                  title: 'Estadísticas base',
                  child: _Stats(stats: detail.stats, color: color),
                ),
                _Section(
                  title: 'Debilidades y resistencias',
                  child: _Matchups(matchups: detail.matchups),
                ),
              ],
            ),
            _TabList(
              key: const PageStorageKey('evolutions'),
              children: [_Evolutions(detail: detail)],
            ),
            // Clave por forma: al cambiar de forma, los filtros vuelven a
            // los de por defecto.
            PokemonMovesView(
              key: ValueKey('moves-${detail.pokemon.id}'),
              detail: detail,
            ),
          ],
        ),
      ),
    );
  }
}

/// El contenido de una pestaña, con el mismo margen en todas.
class _TabList extends StatelessWidget {
  const _TabList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: children,
    );
  }
}

/// Mantiene las pestañas fijas debajo de la barra mientras el encabezado se
/// desplaza.
class _TabBarHeader extends SliverPersistentHeaderDelegate {
  _TabBarHeader(this.tabBar);

  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_TabBarHeader oldDelegate) => oldDelegate.tabBar != tabBar;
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
    this.formSelector,
  });

  final Pokemon pokemon;
  final Object heroTag;
  final String? shinyUrl;

  /// Nombre de la forma («Forma de Alola»). Null en la forma normal.
  final String? formName;

  /// El botón para cambiar de forma. Null si la especie tiene una sola.
  final Widget? formSelector;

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

    // Imagen a la izquierda y datos a la derecha: ocupa la mitad de alto
    // que con todo en una columna.
    return Row(
      children: [
        Stack(
          children: [
            PokemonImage(url: url, size: 150, heroTag: widget.heroTag),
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
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatDexNumber(pokemon.nationalDexNumber),
                style: textTheme.titleMedium?.copyWith(
                  color: Colors.black54,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                pokemon.displayName,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (formName != null)
                Text(
                  formName,
                  style: textTheme.titleSmall?.copyWith(color: Colors.black54),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final type in pokemon.types) TypeChip(type: type),
                ],
              ),
              if (widget.formSelector case final selector?) ...[
                const SizedBox(height: 8),
                selector,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Un botón «Formas (3)» que abre la lista de formas en una hoja inferior.
/// Ocupa una línea en el encabezado en vez de una fila de chips que no cabe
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

    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        visualDensity: VisualDensity.compact,
      ),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        builder: (sheetContext) => SafeArea(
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
                        'Formas de $speciesName',
                        style: Theme.of(sheetContext).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final form in forms)
                      ListTile(
                        title: Text(_formLabel(form, speciesName, language)),
                        selected: form.id == selectedId,
                        trailing: form.id == selectedId
                            ? const Icon(Icons.check)
                            : null,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          onSelected(form.id);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      icon: const Icon(Icons.swap_horiz, size: 18),
      label: Text('Formas (${forms.length})'),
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
      padding: const EdgeInsets.only(bottom: 20),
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

    // Texto arriba y barra abajo, sin anchos fijos: con la letra al 200 %
    // (RNF-ACC-04) los números no se cortan ni empujan la barra.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text(
                value?.toString() ?? '—',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (value != null) ...[
                const SizedBox(width: 12),
                Text('${(fraction * 100).round()} %'),
              ],
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            color: color,
            backgroundColor: color.withValues(alpha: 0.2),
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
                    style: TextStyle(color: secondaryTextColor),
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
          // Crece con el tamaño de la letra del teléfono (RNF-ACC-04).
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(100),
            child: Text(label),
          ),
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
    return Text(text, style: const TextStyle(color: secondaryTextColor));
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

    // Resumen: cuántos y los primeros; la lista completa en una hoja.
    final preview = names.take(4).join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aparece en ${names.length} juegos',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          names.length > 4 ? '$preview…' : preview,
          style: const TextStyle(color: secondaryTextColor),
        ),
        if (names.length > 4)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              // Ocupa como máximo el 70 % de la pantalla: queda espacio
              // arriba para tocar fuera y cerrarla. También se cierra
              // deslizando hacia abajo o con el botón de cerrar.
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.7,
              ),
              builder: (context) => SafeArea(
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
                              'Juegos (${names.length})',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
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
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final name in names)
                              Chip(
                                label: Text(name),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child: const Text('Ver todos'),
          ),
      ],
    );
  }
}
