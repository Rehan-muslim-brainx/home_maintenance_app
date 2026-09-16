import 'dart:io';

import 'package:flutter/material.dart';

/// Circular or rounded thumbnail for an asset photo with a category fallback.
class AssetThumbnail extends StatelessWidget {
  const AssetThumbnail({
    super.key,
    this.imagePath,
    this.size = 52,
    this.borderRadius = 14,
  });

  final String? imagePath;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final path = imagePath;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: path == null || path.isEmpty
            ? ColoredBox(
                color: colors.primaryContainer.withValues(alpha: 0.7),
                child: Icon(
                  Icons.devices_other_rounded,
                  color: colors.onPrimaryContainer,
                  size: size * 0.45,
                ),
              )
            : Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                  color: colors.primaryContainer.withValues(alpha: 0.7),
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: colors.onPrimaryContainer,
                    size: size * 0.4,
                  ),
                ),
              ),
      ),
    );
  }
}
