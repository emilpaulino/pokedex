import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/error/exceptions.dart';

abstract class FavoritesLocalDataSource {
  Stream<List<int>> watchFavoriteIds();

  Future<void> add(int pokemonId, DateTime createdAt);

  Future<void> remove(int pokemonId);
}

class FavoritesLocalDataSourceImpl implements FavoritesLocalDataSource {
  FavoritesLocalDataSourceImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<int>> watchFavoriteIds() {
    final query = _db.select(_db.favorites)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    // watch(): Drift vuelve a emitir cada vez que cambia la tabla Favorites.
    return query.watch().map((rows) => [for (final row in rows) row.pokemonId]);
  }

  @override
  Future<void> add(int pokemonId, DateTime createdAt) async {
    try {
      // Si ya era favorito, se ignora y se queda la fecha original.
      await _db
          .into(_db.favorites)
          .insert(
            FavoritesCompanion(
              pokemonId: Value(pokemonId),
              createdAt: Value(createdAt),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    } catch (e) {
      throw CacheException(e.toString());
    }
  }

  @override
  Future<void> remove(int pokemonId) async {
    try {
      await (_db.delete(
        _db.favorites,
      )..where((t) => t.pokemonId.equals(pokemonId))).go();
    } catch (e) {
      throw CacheException(e.toString());
    }
  }
}

final favoritesLocalDataSourceProvider = Provider<FavoritesLocalDataSource>((
  ref,
) {
  return FavoritesLocalDataSourceImpl(ref.watch(appDatabaseProvider));
});
