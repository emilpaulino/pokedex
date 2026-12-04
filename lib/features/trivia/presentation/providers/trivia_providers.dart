import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/cache/pokemon_image_cache.dart';
import '../../../../core/connectivity/connection_monitor.dart';
import '../../../../core/connectivity/connection_status.dart';
import '../../../pokemon/presentation/providers/pokemon_list_provider.dart';
import '../../data/datasources/trivia_local_data_source.dart';
import '../../data/repositories/trivia_repository_impl.dart';
import '../../domain/entities/achievement.dart';
import '../../domain/entities/trivia_record.dart';
import '../../domain/repositories/trivia_repository.dart';

final triviaRepositoryProvider = Provider<TriviaRepository>((ref) {
  return TriviaRepositoryImpl(
    ref.watch(triviaLocalDataSourceProvider),
    ref.watch(pokemonRepositoryProvider),
    isOnline: () =>
        ref.read(connectionMonitorProvider) == ConnectionStatus.online,
    isImageCached: (url) async =>
        await pokemonImageCache.getFileFromCache(url) != null,
  );
});

/// Las 10 mejores partidas (RF-TRV-03).
final triviaRankingProvider = FutureProvider.autoDispose<List<TriviaRecord>>((
  ref,
) {
  return ref.watch(triviaRepositoryProvider).getRanking();
});

/// Los logros ya desbloqueados (RF-TRV-04).
final unlockedAchievementsProvider =
    FutureProvider.autoDispose<Set<Achievement>>((ref) {
      return ref.watch(triviaRepositoryProvider).getUnlockedAchievements();
    });
