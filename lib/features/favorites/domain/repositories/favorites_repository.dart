abstract class FavoritesRepository {
  Stream<List<int>> watchFavoriteIds();
  Future<void> add(int pokemonId);
  Future<void> remove(int pokemonId);
}
