import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon_type.dart';
import '../../domain/repositories/pokemon_repository.dart';
import 'pokemon_list_provider.dart';

/// Los filtros y el orden elegidos en la hoja de filtros.
class PokemonFilters {
  const PokemonFilters({
    this.typeId,
    this.generationId,
    this.sort = PokemonSort.number,
  });

  final int? typeId;
  final int? generationId;
  final PokemonSort sort;

  /// Si se eligió un tipo o una generación (la lista puede quedar vacía).
  bool get hasFilter => typeId != null || generationId != null;

  /// Si hay algo distinto de lo normal; sirve para marcar el botón.
  bool get isActive => hasFilter || sort != PokemonSort.number;
}

class PokemonFiltersNotifier extends Notifier<PokemonFilters> {
  @override
  PokemonFilters build() => const PokemonFilters();

  /// Elige un tipo. Si ya estaba elegido, lo quita.
  void toggleType(int typeId) {
    _update(
      PokemonFilters(
        typeId: state.typeId == typeId ? null : typeId,
        generationId: state.generationId,
        sort: state.sort,
      ),
    );
  }

  /// Elige una generación. Si ya estaba elegida, la quita.
  void toggleGeneration(int generationId) {
    _update(
      PokemonFilters(
        typeId: state.typeId,
        generationId: state.generationId == generationId ? null : generationId,
        sort: state.sort,
      ),
    );
  }

  void setSort(PokemonSort sort) {
    if (sort == state.sort) return;
    _update(
      PokemonFilters(
        typeId: state.typeId,
        generationId: state.generationId,
        sort: sort,
      ),
    );
  }

  /// Quita todos los filtros y vuelve al orden por número.
  void clear() {
    if (!state.isActive) return;
    _update(const PokemonFilters());
  }

  /// Pone los filtros y el orden guardados al abrir la app.
  void restore(PokemonQuery saved) {
    state = PokemonFilters(
      typeId: saved.typeId,
      generationId: saved.generationId,
      sort: saved.sort,
    );
  }

  void _update(PokemonFilters filters) {
    debugPrint(
      '[Filtros] tipo: ${filters.typeId}, '
      'generación: ${filters.generationId}, orden: ${filters.sort.name}',
    );
    state = filters;
  }
}

final pokemonFiltersProvider =
    NotifierProvider<PokemonFiltersNotifier, PokemonFilters>(
      PokemonFiltersNotifier.new,
    );

/// Lo que se puede elegir en la hoja: los tipos y las generaciones guardados.
class FilterOptions {
  const FilterOptions({required this.types, required this.generations});

  final List<PokemonType> types;
  final List<int> generations;
}

final filterOptionsProvider = FutureProvider<FilterOptions>((ref) async {
  // Se vuelven a leer cuando termina un sync, por si llegaron datos nuevos.
  ref.watch(lastSyncProvider);

  final repository = ref.watch(pokemonRepositoryProvider);
  return FilterOptions(
    types: await repository.getTypes(),
    generations: await repository.getGenerations(),
  );
});
