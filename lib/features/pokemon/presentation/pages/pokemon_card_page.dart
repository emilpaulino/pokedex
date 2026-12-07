import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/pokemon_detail.dart';
import '../utils/formatters.dart';
import '../widgets/pokemon_share_card.dart';

class PokemonCardPage extends StatefulWidget {
  const PokemonCardPage({super.key, required this.detail});
  final PokemonDetail detail;

  @override
  State<PokemonCardPage> createState() => _PokemonCardPageState();
}

class _PokemonCardPageState extends State<PokemonCardPage> {
  /// Marca la tarjeta en pantalla para poder convertirla en imagen.
  final _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    final pokemon = widget.detail.pokemon;

    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              data!.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'pokemon-${pokemon.id}.png',
            ),
          ],
          text:
              '${pokemon.displayName} '
              '${formatDexNumber(pokemon.nationalDexNumber)}',
        ),
      );
    } catch (error) {
      debugPrint('[Card] No se pudo compartir: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo compartir la tarjeta.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pokémon Card')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: RepaintBoundary(
              key: _cardKey,
              child: PokemonShareCard(detail: widget.detail),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: _sharing ? null : _share,
            icon: const Icon(Icons.share),
            label: const Text('Compartir imagen'),
          ),
        ],
      ),
    );
  }
}
