import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/connectivity/connection_monitor.dart';
import '../../../../core/connectivity/connection_status.dart';
import '../../data/datasources/pokemon_local_data_source.dart';
import '../../data/datasources/pokemon_remote_data_source.dart';
import '../../data/repositories/pokemon_repository_impl.dart';
import '../../data/sync/pokemon_catalog_sync.dart';
import '../../domain/repositories/pokemon_repository.dart';

final pokemonRepositoryProvider = Provider<PokemonRepository>((ref) {
  return PokemonRepositoryImpl(
    ref.watch(pokemonLocalDataSourceProvider),
    ref.watch(pokemonRemoteDataSourceProvider),
    ref.watch(pokemonCatalogSyncProvider),
    isOnline: () =>
        ref.read(connectionMonitorProvider) == ConnectionStatus.online,
  );
});

/// Hora de la última sincronización
final lastSyncProvider = StreamProvider<DateTime?>((ref) {
  return ref.watch(pokemonRepositoryProvider).watchLastSync();
});
