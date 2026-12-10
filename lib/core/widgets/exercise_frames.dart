import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// Ek image. Loading par koi spinner nahi, flat tile. Aane par fade-in.
class ExerciseImage extends StatelessWidget {
  final String? url;
  final int cacheWidth;
  final BoxFit fit;

  const ExerciseImage({
    super.key,
    required this.url,
    required this.cacheWidth,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final src = url;
    if (src == null || src.isEmpty) {
      return ColoredBox(color: p.surfaceHigh);
    }

    return Image.network(
      src,
      fit: fit,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        if (frame != null) {
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 220),
            builder: (context, v, c) => Opacity(opacity: v, child: c),
            child: child,
          );
        }
        return ColoredBox(color: p.surfaceHigh);
      },
      errorBuilder: (context, error, stack) {
        debugPrint('Exercise image failed: $src -> $error');
        return ColoredBox(
          color: p.surfaceHigh,
          child: Center(
            child: Icon(
              Icons.fitness_center_rounded,
              size: 24,
              color: p.textDim,
            ),
          ),
        );
      },
    );
  }
}

// Detail aur session ke liye: swipe karke photos dekho, auto-change nahi.
class ExerciseCarousel extends StatefulWidget {
  final List<String> urls;
  final double height;
  final double radius;

  const ExerciseCarousel({
    super.key,
    required this.urls,
    required this.height,
    this.radius = 20,
  });

  @override
  State<ExerciseCarousel> createState() => _ExerciseCarouselState();
}

class _ExerciseCarouselState extends State<ExerciseCarousel> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final count = widget.urls.length;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: widget.height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: count == 0
                ? ColoredBox(color: p.surfaceHigh)
                : PageView.builder(
              controller: _controller,
              itemCount: count,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => ExerciseImage(
                url: widget.urls[i],
                cacheWidth: 720,
              ),
            ),
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(count, (i) {
              final active = i == _page;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? p.accent : p.textDim,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}