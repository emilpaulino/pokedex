import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Fondo general de la app
const appBackgroundColor = Color(0xFFF8F9FC);

/// Fondo de la barra de búsqueda
const searchFieldColor = Color(0xFFEDEEF2);

ThemeData buildAppTheme() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD3263A)),
    scaffoldBackgroundColor: appBackgroundColor,
    appBarTheme: const AppBarTheme(
      backgroundColor: appBackgroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark, // Android
        statusBarBrightness: Brightness.light, // iPhone
        systemNavigationBarColor: appBackgroundColor,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
    ),
    // Barra inferior con el mismo fondo claro de la app (no el rosado que
    // sale del color semilla), una línea arriba para separarla y el mismo
    // gris de la barra de búsqueda para la pestaña elegida.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: searchFieldColor,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Colors.black87
              : secondaryTextColor,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          color: states.contains(WidgetState.selected)
              ? Colors.black87
              : secondaryTextColor,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.bold
              : FontWeight.normal,
        ),
      ),
    ),
  );
}

/// Color por defecto de las tarjetas
const cardFallbackColor = Colors.blueGrey;

/// Color de cada tipo de Pokémon
const pokemonTypeColors = <String, Color>{
  'normal': Color(0xFFA8A878),
  'fire': Color(0xFFF08030),
  'water': Color(0xFF6890F0),
  'electric': Color(0xFFF8D030),
  'grass': Color(0xFF78C850),
  'ice': Color(0xFF98D8D8),
  'fighting': Color(0xFFC03028),
  'poison': Color(0xFFA040A0),
  'ground': Color(0xFFE0C068),
  'flying': Color(0xFFA890F0),
  'psychic': Color(0xFFF85888),
  'bug': Color(0xFFA8B820),
  'rock': Color(0xFFB8A038),
  'ghost': Color(0xFF705898),
  'dragon': Color(0xFF7038F8),
  'dark': Color(0xFF705848),
  'steel': Color(0xFFB8B8D0),
  'fairy': Color(0xFFEE99AC),
};

/// Texto secundario (mensajes vacíos, ayudas). Colors.grey sobre el fondo
/// claro no llega al contraste 4.5:1 que pide RNF-ACC-02; este gris sí.
const secondaryTextColor = Color(0xFF616161);

/// Colores de acierto y fallo en la trivia
const triviaCorrectColor = Color(0xFF2E7D32);
const triviaWrongColor = Color(0xFFC62828);

/// Color de los logros desbloqueados
const achievementColor = Color(0xFFF9A825);

/// Color del corazón de favoritos
const favoriteColor = Color(0xFFE53935);

/// Colores del indicador de conexión
const statusOnlineColor = Color(0xFF2E7D32); // verde
const statusOfflineColor = Color(0xFF616161); // gris
const statusUnavailableColor = Color(0xFFBF360C); // naranja oscuro
const statusSyncingColor = Color(0xFF1565C0); // azul
const statusCheckingColor = Color(0xFF757575); // gris
