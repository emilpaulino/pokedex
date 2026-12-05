import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../app/widgets/connection_indicator.dart';
import '../../../pokemon/presentation/pages/pokemon_detail_page.dart';
import '../../../pokemon/presentation/widgets/pokemon_card.dart';
import '../providers/favorites_providers.dart';

/// Los favoritos, del más reciente al más antiguo (RF-FAV-02).
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritePokemonsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Favoritos',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ConnectionIndicator(),
          ),
        ],
      ),
      body: favorites.when(
        // Al marcar o desmarcar, se sigue viendo la lista anterior.
        skipLoadingOnReload: true,
        data: (page) {
          if (page.pokemons.isEmpty) return const _EmptyFavorites();

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: page.pokemons.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final pokemon = page.pokemons[index];
              return PokemonCard(
                pokemon: pokemon,
                color:
                    pokemonTypeColors[pokemon.primaryType?.name] ??
                    cardFallbackColor,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PokemonDetailPage(
                      pokemonId: pokemon.id,
                      preview: pokemon,
                    ),
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(
          child: Text('No se pudieron leer los favoritos guardados.'),
        ),
      ),
    );
  }
}

/// Estado vacío: explica cómo agregar un favorito (PA-15).
class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Todavía no tienes favoritos.\n'
              'Toca el corazón de un Pokémon para guardarlo aquí. '
              'Tus favoritos también se ven sin Internet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: secondaryTextColor),
            ),
          ],
        ),
      ),
    );
  }
}
