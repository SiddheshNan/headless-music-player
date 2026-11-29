import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../theme/player_theme.dart';

/// Vector painter replicating `assets/logo.svg` cleanly at any DPI.
class BrandLogo extends StatelessWidget {
  final double size;

  const BrandLogo({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _BrandLogoPainter()),
  );
}

class _BrandLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 64.0;
    canvas.save();
    canvas.scale(scale, scale);

    final bgRect = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 64, 64), const Radius.circular(16));
    canvas.drawRRect(bgRect, Paint()..color = const Color(0xFF1D1F24));

    const accent = PlayerPalette.darkPrimary;
    canvas.drawCircle(
      const Offset(32, 32),
      19,
      Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      const Offset(32, 32),
      12,
      Paint()
        ..color = accent.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final triangle = Path()
      ..moveTo(28.5, 26.2)
      ..arcToPoint(const Offset(30.3, 25.16), radius: const Radius.circular(1.2))
      ..lineTo(38.7, 30.23)
      ..arcToPoint(const Offset(38.7, 33.65), radius: const Radius.circular(2.0))
      ..lineTo(30.3, 38.72)
      ..arcToPoint(const Offset(28.5, 37.68), radius: const Radius.circular(1.2))
      ..close();
    canvas.drawPath(triangle, Paint()..color = accent);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Animated 4-bar equalizer next to the currently playing track; holds still while paused.
class EqualizerBars extends StatefulWidget {
  final bool isPlaying;
  final double size;

  const EqualizerBars({super.key, required this.isPlaying, this.size = 16});

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.theme.colors.primary;
    const delays = [0.0, 0.4, 0.7, 0.2];
    const staticHeights = [0.45, 0.75, 0.55, 0.85];

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 0.75),
                  child: FractionallySizedBox(
                    alignment: Alignment.bottomCenter,
                    heightFactor: widget.isPlaying
                        ? 0.35 + 0.65 * (0.5 + 0.5 * math.sin((_controller.value + delays[i]) * 2 * math.pi))
                        : staticHeights[i] * 0.6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cached album art with a crisp fallback matching the web UI's cover macro.
class CoverArtwork extends StatelessWidget {
  final String? coverUrl;
  final double size;
  final double radius;
  final double iconSize;
  final bool showBorder;

  const CoverArtwork({
    super.key,
    required this.coverUrl,
    required this.size,
    this.radius = 10,
    this.iconSize = 20,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final url = coverUrl;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(radius),
        border: showBorder ? Border.all(color: colors.border, width: 1) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: url != null && url.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              fadeInDuration: const Duration(milliseconds: 180),
              placeholder: (_, _) => _FallbackCover(iconSize: iconSize),
              errorWidget: (_, _, _) => _FallbackCover(iconSize: iconSize),
            )
          : _FallbackCover(iconSize: iconSize),
    );
  }
}

class _FallbackCover extends StatelessWidget {
  final double iconSize;

  const _FallbackCover({required this.iconSize});

  @override
  Widget build(BuildContext context) => Center(
    child: Icon(
      FLucideIcons.music,
      size: iconSize,
      color: context.theme.colors.mutedForeground.withValues(alpha: 0.45),
    ),
  );
}

void showPlayerToast(BuildContext context, String message, {bool isError = false}) {
  final colors = context.theme.colors;
  showFToast(
    context: context,
    variant: isError ? FToastVariant.destructive : FToastVariant.primary,
    icon: Icon(
      isError ? FLucideIcons.circleAlert : FLucideIcons.check,
      size: 16,
      color: isError ? colors.destructive : colors.primary,
    ),
    title: Text(message),
    duration: const Duration(seconds: 3),
  );
}
