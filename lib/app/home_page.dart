import 'package:flutter/material.dart';

import '../features/favorites/presentation/pages/favorites_page.dart';
import '../features/pokemon/presentation/pages/pokemon_list_page.dart';
import '../features/trivia/presentation/pages/trivia_home_page.dart';

/// Página principal con la barra de navegación inferior.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  static const _pages = [PokemonListPage(), FavoritesPage(), TriviaHomePage()];

  @override
  Widget build(BuildContext context) {
    // IndexedStack mantiene viva cada pestaña al cambiar: la lista no
    // pierde su posición ni vuelve a cargar.
    final pages = IndexedStack(
      index: _index,
      children: [
        for (var i = 0; i < _pages.length; i++)
          // Una misma tarjeta puede estar en la Pokédex y en Favoritos.
          // Solo la pestaña visible participa en la animación Hero; si no,
          // habría dos Hero con la misma etiqueta en la misma ruta.
          HeroMode(enabled: i == _index, child: _pages[i]),
      ],
    );

    return Scaffold(
      body: pages,
      // Línea fina arriba para separar la barra del contenido.
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Colors.black12)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.catching_pokemon),
              label: 'Pokédex',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border),
              selectedIcon: Icon(Icons.favorite),
              label: 'Favoritos',
            ),
            NavigationDestination(
              icon: Icon(Icons.quiz_outlined),
              selectedIcon: Icon(Icons.quiz),
              label: 'Trivia',
            ),
          ],
        ),
      ),
    );
  }
}
