import '../../../pokemon/domain/entities/pokemon.dart';

/// Una pregunta: la silueta de [pokemon] y cuatro nombres para elegir.
class TriviaQuestion {
  const TriviaQuestion({required this.pokemon, required this.options});

  final Pokemon pokemon;

  /// La respuesta correcta (pokemon.displayName) y tres incorrectas,
  /// mezcladas.
  final List<String> options;
}

/// Lo que hace falta para armar una partida.
class TriviaPool {
  const TriviaPool({required this.answers, required this.names});

  /// Los Pokémon que se van a adivinar (uno por pregunta).
  final List<Pokemon> answers;

  /// Nombres de Pokémon para las opciones incorrectas.
  final List<String> names;
}
