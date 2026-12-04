import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../domain/entities/trivia_record.dart';

abstract class TriviaLocalDataSource {
  Future<void> saveGame(TriviaRecord record, List<TriviaAnswer> answers);

  Future<List<TriviaResultRow>> getRanking(int limit);

  Future<int> countGames();

  Future<List<String>> getUnlockedAchievementIds();

  Future<void> unlockAchievements(List<String> ids, DateTime unlockedAt);
}

class TriviaLocalDataSourceImpl implements TriviaLocalDataSource {
  TriviaLocalDataSourceImpl(this._db);

  final AppDatabase _db;

  @override
  Future<void> saveGame(TriviaRecord record, List<TriviaAnswer> answers) {
    // Una transacción: la partida y sus respuestas se guardan juntas o nada.
    return _db.transaction(() async {
      final resultId = await _db
          .into(_db.triviaResults)
          .insert(
            TriviaResultsCompanion.insert(
              score: record.score,
              correctAnswers: record.correctAnswers,
              totalQuestions: record.totalQuestions,
              playedAt: record.playedAt,
            ),
          );

      await _db.batch((batch) {
        batch.insertAll(_db.triviaAnswers, [
          for (final answer in answers)
            TriviaAnswersCompanion.insert(
              triviaResultId: resultId,
              pokemonId: answer.pokemonId,
              correct: answer.correct,
            ),
        ]);
      });
    });
  }

  @override
  Future<List<TriviaResultRow>> getRanking(int limit) {
    // Usa el índice idx_trivia_results_score.
    final query = _db.select(_db.triviaResults)
      ..orderBy([
        (t) => OrderingTerm.desc(t.score),
        (t) => OrderingTerm.desc(t.playedAt),
      ])
      ..limit(limit);
    return query.get();
  }

  @override
  Future<int> countGames() async {
    final count = _db.triviaResults.id.count();
    final query = _db.selectOnly(_db.triviaResults)..addColumns([count]);
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  @override
  Future<List<String>> getUnlockedAchievementIds() async {
    final rows = await _db.select(_db.achievements).get();
    return [for (final row in rows) row.id];
  }

  @override
  Future<void> unlockAchievements(List<String> ids, DateTime unlockedAt) {
    return _db.batch((batch) {
      batch.insertAll(_db.achievements, [
        for (final id in ids)
          AchievementsCompanion.insert(id: id, unlockedAt: unlockedAt),
      ], mode: InsertMode.insertOrIgnore);
    });
  }
}

final triviaLocalDataSourceProvider = Provider<TriviaLocalDataSource>((ref) {
  return TriviaLocalDataSourceImpl(ref.watch(appDatabaseProvider));
});
