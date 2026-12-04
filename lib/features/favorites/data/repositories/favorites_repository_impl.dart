import 'package:flutter/foundation.dart';

import '../../domain/repositories/favorites_repository.dart';
import '../datasources/favorites_local_data_source.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  FavoritesRepositoryImpl(this._local);

  final FavoritesLocalDataSource _local;

  @override
  Stream<List<int>> watchFavoriteIds() => _local.watchFavoriteIds();

  @override
  Future<void> add(int pokemonId) async {
    // Se mide para comprobar RF-FAV-04 (menos de 150 ms).
    final stopwatch = Stopwatch()..start();
    await _local.add(pokemonId, DateTime.now());
    debugPrint(
      '[Favoritos] $pokemonId agregado en ${stopwatch.elapsedMilliseconds} ms',
    );
  }

  @override
  Future<void> remove(int pokemonId) async {
    final stopwatch = Stopwatch()..start();
    await _local.remove(pokemonId);
    debugPrint(
      '[Favoritos] $pokemonId quitado en ${stopwatch.elapsedMilliseconds} ms',
    );
  }
}
