import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../providers/favorites_providers.dart';

/// El corazón para marcar o desmarcar un favorito, con una animación al
/// cambiar (RF-COM-03). Se usa en la tarjeta y en el detalle.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({
    super.key,
    required this.pokemonId,
    this.downloadDetail = true,
  });

  final int pokemonId;

  /// Si al marcarlo con Internet se descarga su detalle (RF-FAV-03).
  final bool downloadDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Solo se redibuja cuando cambia si ESTE Pokémon es favorito.
    final isFavorite = ref.watch(
      favoriteIdsProvider.select(
        (ids) => ids.value?.contains(pokemonId) ?? false,
      ),
    );

    Future<void> toggle() async {
      final saved = await ref
          .read(favoritesControllerProvider.notifier)
          .toggle(pokemonId, downloadDetail: downloadDetail);
      if (!saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo guardar el favorito.')),
        );
      }
    }

    return IconButton(
      tooltip: isFavorite ? 'Quitar de favoritos' : 'Agregar a favoritos',
      isSelected: isFavorite,
      onPressed: toggle,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: child,
        ),
        child: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          // La clave distinta hace que AnimatedSwitcher anime el cambio.
          key: ValueKey(isFavorite),
          color: isFavorite ? favoriteColor : Colors.black54,
        ),
      ),
    );
  }
}
