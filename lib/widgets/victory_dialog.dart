import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'adventure_widgets.dart';

class VictoryDialog extends StatefulWidget {
  const VictoryDialog({
    super.key,
    required this.stars,
    required this.seconds,
    required this.hints,
    required this.onNext,
    required this.onMap,
    this.hasNext = true,
  });

  final int stars;
  final int seconds;
  final int hints;
  final VoidCallback onNext;
  final VoidCallback onMap;
  final bool hasNext;

  @override
  State<VictoryDialog> createState() => _VictoryDialogState();
}

class _VictoryDialogState extends State<VictoryDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) => CustomPaint(
                    key: const ValueKey('victory-particles'),
                    painter: _CelebrationPainter(_controller.value),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Dialog(
                  insetPadding: EdgeInsets.zero,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(26, 30, 26, 24),
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          final entrance = CurvedAnimation(
                            parent: _controller,
                            curve: const Interval(
                              0,
                              0.18,
                              curve: Curves.easeOutBack,
                            ),
                          ).value;
                          return Opacity(
                            opacity: entrance.clamp(0, 1),
                            child: Transform.scale(
                              scale: 0.84 + entrance * 0.16,
                              child: child,
                            ),
                          );
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _AnimatedTrophy(controller: _controller),
                            const SizedBox(height: 15),
                            Text(
                              _headline,
                              key: const ValueKey('victory-headline'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _encouragement,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AdventureColors.ink.withValues(
                                  alpha: 0.64,
                                ),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var index = 0; index < 3; index++)
                                  _AnimatedStar(
                                    controller: _controller,
                                    index: index,
                                    lit: index < widget.stars,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: AdventureColors.cream,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _ResultStat(
                                    label: '用时',
                                    value: formatDuration(widget.seconds),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 34,
                                    color: const Color(0xFFE0D6C6),
                                  ),
                                  _ResultStat(
                                    label: '提示',
                                    value: '${widget.hints} 次',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (widget.hasNext) ...[
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  key: const ValueKey('victory-next'),
                                  onPressed: widget.onNext,
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                  label: const Text('前往下一关'),
                                ),
                              ),
                              const SizedBox(height: 9),
                            ],
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                key: const ValueKey('victory-map'),
                                onPressed: widget.onMap,
                                icon: const Icon(Icons.map_rounded),
                                label: const Text('返回冒险地图'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String get _headline => widget.stars == 3 ? '三星完美通关！' : '太棒啦！';

  String get _encouragement => switch (widget.stars) {
    3 => '逻辑小达人，整张数字地图都在为你闪光！',
    2 => '推理越来越稳啦，再挑战一次就能摘满星星！',
    _ => '勇敢完成就是胜利，下一站继续闪闪发光！',
  };
}

class _AnimatedTrophy extends StatelessWidget {
  const _AnimatedTrophy({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final progress = Curves.elasticOut.transform(
          const Interval(0.02, 0.34).transform(controller.value),
        );
        final bob =
            math.sin(controller.value * math.pi * 8) *
            3 *
            (1 - controller.value).clamp(0, 1);
        return Transform.translate(
          offset: Offset(0, -18 * (1 - progress) + bob),
          child: Transform.scale(
            scale: 0.5 + progress * 0.5,
            child: Container(
              key: const ValueKey('victory-trophy'),
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: AdventureColors.sunshine,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AdventureColors.sunshine.withValues(alpha: 0.48),
                    blurRadius: 22,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: AdventureColors.ink,
                size: 50,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AnimatedStar extends StatelessWidget {
  const _AnimatedStar({
    required this.controller,
    required this.index,
    required this.lit,
  });

  final AnimationController controller;
  final int index;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final start = 0.1 + index * 0.1;
        final end = start + 0.26;
        final raw = Interval(start, end).transform(controller.value);
        final progress = Curves.elasticOut.transform(raw);
        return Transform.rotate(
          angle: (1 - raw) * (index.isEven ? -0.5 : 0.5),
          child: Transform.scale(
            scale: progress,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(
                key: ValueKey('victory-star-$index'),
                lit ? Icons.star_rounded : Icons.star_outline_rounded,
                color: lit ? AdventureColors.sunshine : const Color(0xFFC9C2B8),
                size: 50,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
        Text(
          label,
          style: TextStyle(
            color: AdventureColors.ink.withValues(alpha: 0.55),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  _CelebrationPainter(this.progress);

  final double progress;

  static const _colors = [
    AdventureColors.coral,
    AdventureColors.teal,
    AdventureColors.sunshine,
    AdventureColors.violet,
    AdventureColors.sky,
    Color(0xFFFF9FC5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < 74; index++) {
      final random = math.Random(index * 977 + 31);
      final burstSide = index.isEven ? -1.0 : 1.0;
      final origin = Offset(
        size.width * (index.isEven ? 0.18 : 0.82),
        size.height * 0.74,
      );
      final speedX = (30 + random.nextDouble() * 170) * burstSide;
      final speedY = -(130 + random.nextDouble() * 300);
      final time = progress * 2.15;
      final x = origin.dx + speedX * time + math.sin(time * 4 + index) * 9;
      final y = origin.dy + speedY * time + 150 * time * time;
      if (y < -30 || y > size.height + 30) continue;

      final opacity = (1 - math.max(0, progress - 0.72) / 0.28).clamp(0, 1);
      final paint = Paint()
        ..color = _colors[index % _colors.length].withValues(
          alpha: opacity.toDouble(),
        );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(time * (3 + random.nextDouble() * 7));
      if (index % 5 == 0) {
        _drawStar(canvas, paint, 7 + random.nextDouble() * 4);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: 5 + random.nextDouble() * 5,
              height: 10 + random.nextDouble() * 8,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }

    for (var index = 0; index < 22; index++) {
      final random = math.Random(4000 + index * 61);
      final drift = (progress + random.nextDouble()) % 1;
      final x =
          random.nextDouble() * size.width +
          math.sin(drift * math.pi * 2 + index) * 18;
      final y = -24 + drift * (size.height + 48);
      final paint = Paint()
        ..color = _colors[(index + 2) % _colors.length].withValues(alpha: 0.72);
      _drawStarAt(canvas, Offset(x, y), paint, 4 + random.nextDouble() * 4);
    }
  }

  void _drawStarAt(Canvas canvas, Offset center, Paint paint, double radius) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    _drawStar(canvas, paint, radius);
    canvas.restore();
  }

  void _drawStar(Canvas canvas, Paint paint, double radius) {
    final path = Path();
    for (var point = 0; point < 10; point++) {
      final angle = -math.pi / 2 + point * math.pi / 5;
      final distance = point.isEven ? radius : radius * 0.42;
      final offset = Offset(
        math.cos(angle) * distance,
        math.sin(angle) * distance,
      );
      if (point == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
