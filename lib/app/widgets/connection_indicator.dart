import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

import '../../core/connectivity/connection_monitor.dart';
import '../../core/connectivity/connection_status.dart';
import '../../core/network/api_outage_simulation.dart';
import '../../features/pokemon/presentation/providers/catalog_sync_provider.dart';
import '../../features/pokemon/presentation/providers/pokemon_list_controller.dart';
import '../../features/pokemon/presentation/providers/pokemon_list_provider.dart';
import '../theme.dart';

class ConnectionIndicator extends ConsumerWidget {
  const ConnectionIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(connectionMonitorProvider);
    final isSyncing = ref.watch(catalogSyncProvider).isSyncing;
    final look = _lookFor(status, isSyncing);
    final lastSync = ref.watch(lastSyncProvider).value;
    final list = ref.watch(pokemonListControllerProvider).value;

    void openSheet() {
      ref.read(connectionMonitorProvider.notifier).checkNow();
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => const _StatusSheet(),
      );
    }

    // Lo que lee TalkBack (IND-05): el estado, de dónde vienen los datos y
    // de qué hora son; lo mismo que muestra el panel.
    final description = [
      look.label,
      ?_describeConnection(status),
      _describeOrigin(list, lastSync),
      if (isSyncing) 'Descargando el catálogo en segundo plano.',
    ].join('. ');

    return Semantics(
      button: true,
      label: description,
      hint: 'Toca para ver el detalle de la conexión',
      onTap: openSheet,
      excludeSemantics: true,
      child: _indicator(context, ref, look, openSheet),
    );
  }

  Widget _indicator(
    BuildContext context,
    WidgetRef ref,
    _IndicatorLook look,
    VoidCallback openSheet,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: openSheet,
      onLongPress: kDebugMode
          ? () => _toggleOutageSimulation(context, ref)
          : null,
      child: SizedBox(
        width: 84,
        height: 48,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(look.icon, color: look.color, size: 18),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                look.label,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: look.color, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Solo en modo debug: activa o desactiva la simulación de API caída.
  void _toggleOutageSimulation(BuildContext context, WidgetRef ref) {
    ref.read(apiOutageSimulationProvider.notifier).toggle();
    final isActive = ref.read(apiOutageSimulationProvider);

    debugPrint(
      '[Simulación] API caída ${isActive ? 'activada' : 'desactivada'}',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isActive
              ? 'Simulación activada: PokeAPI no responde'
              : 'Simulación desactivada',
        ),
      ),
    );

    // Comprueba enseguida para que el indicador cambie sin esperar.
    ref.read(connectionMonitorProvider.notifier).checkNow();
  }
}

/// Panel que se abre al tocar el indicador.
class _StatusSheet extends ConsumerWidget {
  const _StatusSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(connectionMonitorProvider);
    final isSyncing = ref.watch(catalogSyncProvider).isSyncing;
    final lastSync = ref.watch(lastSyncProvider).value;
    final list = ref.watch(pokemonListControllerProvider).value;

    final look = _lookFor(status, isSyncing);
    final connection = _describeConnection(status);
    final origin = _describeOrigin(list, lastSync);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Icon(look.icon, color: look.color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    look.label,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  if (connection != null) Text(connection),
                  Text(origin),
                  if (isSyncing)
                    const Text('Descargando el catálogo en segundo plano.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Símbolo, color y texto corto de cada estado.
class _IndicatorLook {
  const _IndicatorLook(this.icon, this.color, this.label);

  final IconData icon;
  final Color color;
  final String label;
}

_IndicatorLook _lookFor(ConnectionStatus status, bool isSyncing) {
  if (isSyncing) {
    return const _IndicatorLook(
      Icons.sync,
      statusSyncingColor,
      'Sincronizando',
    );
  }

  return switch (status) {
    ConnectionStatus.online => const _IndicatorLook(
      Icons.circle,
      statusOnlineColor,
      'En línea',
    ),
    ConnectionStatus.offline => const _IndicatorLook(
      Icons.circle_outlined,
      statusOfflineColor,
      'Sin conexión',
    ),
    ConnectionStatus.serviceUnavailable => const _IndicatorLook(
      Icons.warning_rounded,
      statusUnavailableColor,
      'Sin servicio',
    ),
    ConnectionStatus.checking => const _IndicatorLook(
      Icons.circle_outlined,
      statusCheckingColor,
      'Verificando',
    ),
  };
}

/// Qué pasa con la conexión. En línea no hace falta decir nada más.
String? _describeConnection(ConnectionStatus status) {
  return switch (status) {
    ConnectionStatus.online => null,
    ConnectionStatus.offline => 'No hay conexión a Internet.',
    ConnectionStatus.serviceUnavailable =>
      'El servidor de PokeAPI no responde.',
    ConnectionStatus.checking => 'Comprobando la conexión…',
  };
}

/// De dónde vienen los datos que se ven y de qué hora son (IND-04).
String _describeOrigin(PokemonListState? list, DateTime? lastSync) {
  if (list == null) return 'Cargando la lista…';

  final loadedAt = list.loadedAt;
  if (list.fromApi && loadedAt != null) {
    return 'Mostrando datos de PokeAPI, cargados ${_formatTime(loadedAt)}.';
  }

  if (list.pokemons.isEmpty) return 'Todavía no hay datos guardados.';
  if (lastSync == null) return 'Mostrando datos guardados.';
  return 'Mostrando datos guardados, actualizados ${_formatTime(lastSync)}.';
}

String _formatTime(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');

  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final period = time.hour < 12 ? 'AM' : 'PM';
  final clock = 'a las $hour12:${two(time.minute)} $period';

  final now = DateTime.now();
  final isToday =
      time.year == now.year && time.month == now.month && time.day == now.day;
  return isToday ? clock : 'el ${two(time.day)}/${two(time.month)} $clock';
}
