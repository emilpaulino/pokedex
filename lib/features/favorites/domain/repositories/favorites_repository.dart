/// Los favoritos solo existen en el teléfono: la API no sabe de ellos y el
/// sync nunca los toca (OF-07, OF-21). Se guarda el id de la forma y cuándo
/// se marcó.
abstract class FavoritesRepository {
  /// Los ids de los favoritos, el más reciente primero. Emite de nuevo cada
  /// vez que se marca o se desmarca uno (RF-FAV-04).
  Stream<List<int>> watchFavoriteIds();

  Future<void> add(int pokemonId);

  Future<void> remove(int pokemonId);
}
