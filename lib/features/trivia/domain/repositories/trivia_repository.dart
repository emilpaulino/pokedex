import '../entities/achievement.dart';
import '../entities/trivia_question.dart';
import '../entities/trivia_record.dart';

abstract class TriviaRepository {
  Future<TriviaPool> getPool({required int count});

  /// Guarda la partida y sus respuestas en una sola transacción
  Future<void> saveGame(TriviaRecord record, List<TriviaAnswer> answers);

  /// Las mejores partidas, de mayor a menor puntuación.
  Future<List<TriviaRecord>> getRanking({int limit = 10});

  Future<int> countGames();

  Future<Set<Achievement>> getUnlockedAchievements();

  Future<void> unlockAchievements(
    Set<Achievement> achievements,
    DateTime unlockedAt,
  );
}
