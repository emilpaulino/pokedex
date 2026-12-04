import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../pokemon/domain/entities/pokemon.dart';
import '../../../pokemon/domain/repositories/pokemon_repository.dart';
import '../../domain/entities/achievement.dart';
import '../../domain/entities/trivia_question.dart';
import '../../domain/entities/trivia_record.dart';
import '../../domain/repositories/trivia_repository.dart';
import '../datasources/trivia_local_data_source.dart';

class TriviaRepositoryImpl implements TriviaRepository {
  TriviaRepositoryImpl(
    this._local,
    this._pokemon, {
    required this._isOnline,
    required this._isImageCached,
  });

  final TriviaLocalDataSource _local;
  final PokemonRepository _pokemon;
  final bool Function() _isOnline;

  /// Si la imagen de esa dirección está en la caché del teléfono.
  final Future<bool> Function(String url) _isImageCached;

  final _random = Random();

  /// Con Internet se piden a la API varios más de los que hacen falta, para
  /// tener nombres para las opciones incorrectas.
  static const _onlineCandidatesPerQuestion = 4;

  @override
  Future<TriviaPool> getPool({required int count}) async {
    // El catálogo guardado dice qué Pokémon existen; se eligen al azar.
    final ids = [...await _pokemon.getDefaultPokemonIds()]..shuffle(_random);

    if (_isOnline()) {
      final page = await _pokemon.getPokemonsByIds(
        ids.take(count * _onlineCandidatesPerQuestion).toList(),
      );
      final pokemons = [
        for (final pokemon in page.pokemons)
          if (pokemon.artworkUrl.isNotEmpty) pokemon,
      ];
      debugPrint(
        '[Trivia] ${pokemons.length} candidatos (API: ${page.fromApi})',
      );
      return TriviaPool(
        answers: pokemons.take(count).toList(),
        names: [for (final pokemon in pokemons) pokemon.displayName],
      );
    }

    // Sin Internet: solo sirven los que tienen la imagen guardada.
    final page = await _pokemon.getPokemonsByIds(ids);
    final withImage = <Pokemon>[];
    for (final pokemon in page.pokemons) {
      if (withImage.length == count) break;
      if (pokemon.artworkUrl.isEmpty) continue;
      if (await _isImageCached(pokemon.artworkUrl)) withImage.add(pokemon);
    }
    debugPrint(
      '[Trivia] Sin Internet: ${withImage.length} con imagen guardada',
    );

    return TriviaPool(
      answers: withImage,
      names: [for (final pokemon in page.pokemons) pokemon.displayName],
    );
  }

  @override
  Future<void> saveGame(TriviaRecord record, List<TriviaAnswer> answers) =>
      _local.saveGame(record, answers);

  @override
  Future<List<TriviaRecord>> getRanking({int limit = 10}) async {
    final rows = await _local.getRanking(limit);
    return [
      for (final row in rows)
        TriviaRecord(
          score: row.score,
          correctAnswers: row.correctAnswers,
          totalQuestions: row.totalQuestions,
          playedAt: row.playedAt,
        ),
    ];
  }

  @override
  Future<int> countGames() => _local.countGames();

  @override
  Future<Set<Achievement>> getUnlockedAchievements() async {
    final ids = await _local.getUnlockedAchievementIds();
    return {for (final id in ids) ?Achievement.fromId(id)};
  }

  @override
  Future<void> unlockAchievements(
    Set<Achievement> achievements,
    DateTime unlockedAt,
  ) {
    return _local.unlockAchievements([
      for (final achievement in achievements) achievement.id,
    ], unlockedAt);
  }
}
