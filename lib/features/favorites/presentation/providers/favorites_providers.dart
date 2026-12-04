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

/// Los ids de los favoritos, el más reciente primero. Lo escuchan el corazón
/// de las tarjetas y del detalle, y la página de favoritos: al marcar uno,
/// todos se actualizan solos (RF-FAV-04).
final favoriteIdsProvider = StreamProvider<List<int>>((ref) {
  return ref.watch(favoritesRepositoryProvider).watchFavoriteIds();
});

/// Los Pokémon favoritos en el orden en que se marcaron. Con Internet vienen
/// de la API y sin Internet de la base, igual que la lista. Se recalcula al
/// marcar o desmarcar, y al cambiar la conexión.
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

  /// Marca o desmarca un favorito. Devuelve false si no se pudo guardar.
  ///
  /// Al marcarlo con Internet, pide también su detalle, que se guarda en la
  /// base, para que el favorito se vea completo sin conexión (RF-FAV-03).
  /// Desde el detalle no hace falta: ya se descargó al abrirlo.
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
