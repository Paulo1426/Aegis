import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

/// Miniatura de una foto o de un fotograma de video. Usar con
/// `key: ValueKey(asset.id)` en listas.
class AssetThumbnail extends StatefulWidget {
  const AssetThumbnail({
    super.key,
    required this.asset,
    this.pixels = 160,
    this.fit = BoxFit.cover,
  });

  final AssetEntity asset;
  final int pixels;
  final BoxFit fit;

  @override
  State<AssetThumbnail> createState() => _AssetThumbnailState();
}

class _AssetThumbnailState extends State<AssetThumbnail> {
  // Se pide una sola vez: reconstruir la fila no vuelve a decodificar.
  late final Future<Uint8List?> _bytes = widget.asset.thumbnailDataWithSize(
    ThumbnailSize.square(widget.pixels),
    quality: 85,
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _bytes,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes == null) {
        return Center(
          child: Icon(
            snapshot.connectionState == ConnectionState.done
                ? Icons.broken_image_outlined
                : Icons.image_outlined,
          ),
        );
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(
            bytes,
            fit: widget.fit,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
          ),
          if (widget.asset.type == AssetType.video)
            const Center(
              child: Icon(Icons.play_circle_fill, color: Colors.white),
            ),
        ],
      );
    },
  );
}
