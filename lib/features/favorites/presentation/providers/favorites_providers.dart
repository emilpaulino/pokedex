import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/connectivity/connection_monitor.dart';
import '../../../../core/connectivity/connection_status.dart';
import '../../../../core/error/exceptions.dart';
import '../../../pokemon/domain/repositories/pokemon_repository.dart';
import '../../../pokemon/presentation/providers/pokemon_list_provider.dart';
import '../../data/datasources/favorites_local_data_source.dart';
import '../../data/repositories/favorites_repository_impl.dart';
import '../../domain/repositories/favorites_repository.dart';

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  return FavoritesRepositoryImpl(ref.watch(favoritesLocalDataSourceProvider));
});

final favoriteIdsProvider = StreamProvider<List<int>>((ref) {
  return ref.watch(favoritesRepositoryProvider).watchFavoriteIds();
});

final favoritePokemonsProvider = FutureProvider<PokemonPage>((ref) async {
  ref.watch(
    connectionMonitorProvider.select((s) => s == ConnectionStatus.online),
  );
  final ids = await ref.watch(favoriteIdsProvider.future);
  return ref.read(pokemonRepositoryProvider).getPokemonsByIds(ids);
});

class FavoritesController extends Notifier<void> {
  @override
  void build() {}

  Future<bool> toggle(int pokemonId, {bool downloadDetail = true}) async {
    final repository = ref.read(favoritesRepositoryProvider);
    final ids = ref.read(favoriteIdsProvider).value ?? const <int>[];

    try {
      if (ids.contains(pokemonId)) {
        await repository.remove(pokemonId);
        return true;
      }
      await repository.add(pokemonId);
    } on CacheException catch (error) {
      debugPrint('[Favoritos] No se pudo guardar: ${error.message}');
      return false;
    }

    final isOnline =
        ref.read(connectionMonitorProvider) == ConnectionStatus.online;
    if (downloadDetail && isOnline) {
      // No se espera: el corazón ya cambió y el detalle se guarda por detrás.
      unawaited(
        ref.read(pokemonRepositoryProvider).getPokemonDetail(pokemonId),
      );
    }
    return true;
  }
}

final favoritesControllerProvider = NotifierProvider<FavoritesController, void>(
  FavoritesController.new,
);
