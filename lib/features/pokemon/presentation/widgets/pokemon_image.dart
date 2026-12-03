import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/cache/pokemon_image_cache.dart';

class PokemonImage extends StatelessWidget {
  const PokemonImage({
    super.key,
    required this.url,
    required this.size,
    this.heroTag,
  });

  final String url;
  final double size;
  final Object? heroTag;

  static String heroTagFor(int pokemonId) => 'pokemon-image-$pokemonId';

  @override
  Widget build(BuildContext context) {
    final image = SizedBox.square(
      dimension: size,
      child: CachedNetworkImage(
        imageUrl: url,
        cacheManager: pokemonImageCache,
        // Se decodifica al tamaño en que se ve, no a 475 × 475
        memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        fit: BoxFit.contain,
        placeholder: (context, url) => const Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        errorWidget: (context, url, error) => Icon(
          Icons.catching_pokemon,
          size: size / 2,
          color: Colors.black26,
        ),
      ),
    );

    final tag = heroTag;
    return tag == null ? image : Hero(tag: tag, child: image);
  }
}