import '../../../pokemon/domain/entities/pokemon.dart';

class TriviaQuestion {
  const TriviaQuestion({required this.pokemon, required this.options});
  final Pokemon pokemon;
  final List<String> options;
}

class TriviaPool {
  const TriviaPool({required this.answers, required this.names});

  /// Los Pokémon que se van a adivinar (uno por pregunta).
  final List<Pokemon> answers;
  /// Nombres de Pokémon para las opciones incorrectas.
  final List<String> names;
}
