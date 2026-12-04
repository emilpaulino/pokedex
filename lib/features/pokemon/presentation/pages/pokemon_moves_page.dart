import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/widgets/connection_indicator.dart';
import '../../../../core/l10n/app_language_provider.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../providers/pokemon_detail_provider.dart';
import '../utils/formatters.dart';
import '../widgets/type_chip.dart';

/// Los métodos que pide RF-DET-05, con su texto.
const _methods = [
  ('level-up', 'Nivel'),
  ('machine', 'MT'),
  ('tutor', 'Tutor'),
  ('egg', 'Huevo'),
];

/// Los movimientos de una forma (RF-DET-05): por defecto el grupo de juegos
/// más reciente y el método por nivel; filtro por método, orden por nivel o
/// por nombre, y una lista virtualizada (solo se construyen las filas que se
/// ven).
class PokemonMovesPage extends ConsumerStatefulWidget {
  const PokemonMovesPage({super.key, required this.pokemonId});

  final int pokemonId;

  @override
  ConsumerState<PokemonMovesPage> createState() => _PokemonMovesPageState();
}

class _PokemonMovesPageState extends ConsumerState<PokemonMovesPage> {
  /// El grupo de juegos elegido. Null: todavía no se eligió y se usa el más
  /// reciente.
  int? _versionGroupId;
  String _method = 'level-up';
  bool _sortByName = false;

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(appLanguageProvider);

    // El mismo provider del detalle, que sigue abierto debajo: no se vuelve
    // a pedir nada a la API ni a la base.
    final result = ref.watch(pokemonDetailProvider(widget.pokemonId));
    final detail = result.value?.detail;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          detail == null
              ? 'Movimientos'
              : 'Movimientos de ${detail.pokemon.displayName}',
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ConnectionIndicator(),
          ),
        ],
      ),
      body: detail != null
          ? _buildMoves(detail, language)
          : Center(
              child: result.isLoading
                  ? const CircularProgressIndicator()
                  : const Text('No se pudieron leer los movimientos.'),
            ),
    );
  }

  Widget _buildMoves(PokemonDetail detail, String language) {
    final groups = detail.versionGroups;
    if (groups.isEmpty) {
      return const Center(child: Text('No aprende movimientos registrados.'));
    }

    // El elegido, o el más reciente (la lista va del más antiguo al más
    // reciente).
    final groupId = _versionGroupId ?? groups.last.id;
    final inGroup = [
      for (final move in detail.moves)
        if (move.versionGroupId == groupId) move,
    ];

    String nameOf(PokemonMove move) =>
        localizedName(move.names, move.name, language);

    final moves = [
      for (final move in inGroup)
        if (move.learnMethod == _method) move,
    ];
    moves.sort((a, b) {
      if (!_sortByName && a.level != b.level) {
        return a.level.compareTo(b.level);
      }
      return nameOf(a).compareTo(nameOf(b));
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Juego: el más reciente primero.
              DropdownButton<int>(
                value: groupId,
                isExpanded: true,
                items: [
                  for (final group in groups.reversed)
                    DropdownMenuItem(
                      value: group.id,
                      child: Text(
                        localizedName(group.names, group.name, language),
                      ),
                    ),
                ],
                onChanged: (id) => setState(() => _versionGroupId = id),
              ),
              const SizedBox(height: 8),
              // Método, con cuántos movimientos tiene en este juego.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (method, label) in _methods)
                    ChoiceChip(
                      label: Text(
                        '$label (${inGroup.where((m) => m.learnMethod == method).length})',
                      ),
                      selected: _method == method,
                      onSelected: (_) => setState(() => _method = method),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Por nivel')),
                  ButtonSegment(value: true, label: Text('Por nombre')),
                ],
                selected: {_sortByName},
                onSelectionChanged: (selection) =>
                    setState(() => _sortByName = selection.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: moves.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'No aprende movimientos por este método en este juego.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              // ListView.builder: solo construye las filas que se ven, así
              // que cientos de movimientos no trancan la pantalla.
              : ListView.builder(
                  itemCount: moves.length,
                  itemBuilder: (context, index) {
                    final move = moves[index];
                    return ListTile(
                      leading: _method == 'level-up'
                          ? SizedBox(
                              width: 40,
                              child: Text(
                                // Nivel 0: lo aprende al evolucionar.
                                move.level == 0 ? 'Evo.' : '${move.level}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : null,
                      title: Text(nameOf(move)),
                      trailing: TypeChip(type: move.type),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
