import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cuánto se espera después de la última letra antes de buscar (RF-CAT-03).
const searchDebounce = Duration(milliseconds: 500);

/// El texto del buscador, ya con la espera aplicada.
class SearchTextNotifier extends Notifier<String> {
  Timer? _timer;

  @override
  String build() {
    ref.onDispose(() => _timer?.cancel());
    return '';
  }

  /// Se llama con cada letra. El texto solo se guarda cuando se deja de escribir.
  void onChanged(String input) {
    _timer?.cancel();
    _timer = Timer(searchDebounce, () {
      final text = input.trim();
      debugPrint('[Búsqueda] "$text"');
      state = text;
    });
  }

  /// Pone el texto guardado al abrir la app, sin esperar.
  void restore(String text) => state = text;

}



final searchTextProvider = NotifierProvider<SearchTextNotifier, String>(
  SearchTextNotifier.new,
);