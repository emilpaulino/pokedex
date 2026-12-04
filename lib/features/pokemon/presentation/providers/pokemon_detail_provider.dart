import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/connectivity/connection_monitor.dart';
import '../../../../core/connectivity/connection_status.dart';
import '../../../../core/error/failures.dart';
import '../../domain/repositories/pokemon_repository.dart';
import 'pokemon_list_provider.dart';

final pokemonDetailProvider = FutureProvider.autoDispose
    .family<PokemonDetailResult, int>((ref, id) async {
      ref.watch(
        connectionMonitorProvider.select((s) => s == ConnectionStatus.online),
      );

      final result = await ref
          .read(pokemonRepositoryProvider)
          .getPokemonDetail(id);

      if (!ref.mounted) return result;

      final failure = result.failure;
      if (failure != null && failure is! CacheFailure) {
        ref.read(connectionMonitorProvider.notifier).checkNow();
      }

      return result;
    });
