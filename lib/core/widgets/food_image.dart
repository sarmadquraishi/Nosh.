import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Remote food photo with a themed placeholder when the URL is empty or fails.
class FoodImage extends StatelessWidget {
  const FoodImage({required this.url, super.key});

  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return const FoodPlaceholder();
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, _) => const FoodPlaceholder(),
      errorWidget: (_, _, _) => const FoodPlaceholder(),
    );
  }
}

class FoodPlaceholder extends StatelessWidget {
  const FoodPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.restaurant_rounded,
          color: scheme.primary,
          size: 36,
        ),
      ),
    ).animate(onPlay: (controller) => controller.repeat()).shimmer(
          duration: 1400.ms,
          color: scheme.surface.withValues(alpha: 0.35),
        );
  }
}
