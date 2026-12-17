import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/level_catalog.dart';
import '../theme/app_theme.dart';
import '../widgets/adventure_widgets.dart';
import 'achievements_screen.dart';
import 'game_screen.dart';
import 'level_map_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final today = DateTime.now();
    final dateKey = _dateKey(today);
    final completedToday = controller.dailyCompleted.contains(dateKey);
    final nextIndex = LevelCatalog.levels.indexWhere(
      (level) => controller.starsFor(level.id) == 0,
    );
    final nextLevel = LevelCatalog
        .levels[nextIndex < 0 ? LevelCatalog.levels.length - 1 : nextIndex];
    final resumeData = controller.activeGame;
    final resumeLevel = _resumeLevel(resumeData);
    final heroLevel = resumeLevel ?? nextLevel;
    final savedDailyDate = resumeData?['dailyDate'];
    final resumeDailyDate =
        savedDailyDate is String && savedDailyDate.isNotEmpty
        ? savedDailyDate
        : null;

    return Scaffold(
      body: AdventureBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 44 : 20,
                  vertical: 18,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1050),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TopBar(controller: controller),
                        const SizedBox(height: 26),
                        _HeroCard(
                          level: heroLevel,
                          isResume: resumeLevel != null,
                          onContinue: () => _openGame(
                            context,
                            heroLevel,
                            dailyDate: resumeDailyDate,
                            resumeData: resumeLevel == null ? null : resumeData,
                          ),
                        ),
                        const SizedBox(height: 28),
                        const SectionHeading(
                          eyebrow: 'TODAY · 今日任务',
                          title: '出发前，挑一个小挑战',
                        ),
                        const SizedBox(height: 16),
                        if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _DailyCard(
                                  date: today,
                                  completed: completedToday,
                                  onTap: () => _openGame(
                                    context,
                                    LevelSpec.daily(today),
                                    dailyDate: dateKey,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _PracticeCard(
                                  onTap: () => _showPractice(context),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _MapCard(onTap: () => _openMap(context)),
                              ),
                            ],
                          )
                        else ...[
                          _DailyCard(
                            date: today,
                            completed: completedToday,
                            onTap: () => _openGame(
                              context,
                              LevelSpec.daily(today),
                              dailyDate: dateKey,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _PracticeCard(
                                  compact: true,
                                  onTap: () => _showPractice(context),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _MapCard(
                                  compact: true,
                                  onTap: () => _openMap(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 28),
                        _ParentNote(onTap: () => _openAchievements(context)),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _openGame(
    BuildContext context,
    LevelSpec level, {
    String? dailyDate,
    Map<String, Object?>? resumeData,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          level: level,
          dailyDate: dailyDate,
          resumeData: resumeData,
        ),
      ),
    );
  }

  void _openMap(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LevelMapScreen()));
  }

  void _openAchievements(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AchievementsScreen()));
  }

  void _showPractice(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _PracticeSheet(),
    );
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static LevelSpec? _resumeLevel(Map<String, Object?>? data) {
    final value = data?['level'];
    if (value is! Map) return null;
    final level = value.cast<String, Object?>();
    if (level['id'] is! String ||
        level['size'] is! num ||
        level['mode'] is! String ||
        level['difficulty'] is! String) {
      return null;
    }
    return LevelSpec.fromJson(level);
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AdventureColors.coral,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33E75F55),
                offset: Offset(0, 6),
                blurRadius: 16,
              ),
            ],
          ),
          child: const Icon(
            Icons.grid_view_rounded,
            color: Colors.white,
            size: 30,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            '聪明格',
            style: TextStyle(
              color: AdventureColors.ink,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
        ),
        IconButton.filledTonal(
          tooltip: '成就与家长设置',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AchievementsScreen()),
          ),
          icon: const Icon(Icons.emoji_events_rounded),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.level,
    required this.onContinue,
    required this.isResume,
  });

  final LevelSpec level;
  final VoidCallback onContinue;
  final bool isResume;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 225),
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AdventureColors.ink,
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3324344A),
            offset: Offset(0, 12),
            blurRadius: 28,
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final artworkSize = constraints.maxWidth < 300
              ? 92.0
              : constraints.maxWidth < 380
              ? 118.0
              : 160.0;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                key: const ValueKey('hero-copy'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AdventureColors.sunshine,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '第 ${level.chapter} 章 · 第 ${level.stage} 关',
                        style: const TextStyle(
                          color: AdventureColors.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isResume ? '继续：${level.title}' : '下一站：${level.title}',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontSize: constraints.maxWidth < 300 ? 25 : 31,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${level.size}×${level.size} · ${level.mode.label} · ${level.difficulty.label}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: onContinue,
                      icon: const Icon(Icons.explore_rounded),
                      label: const Text('继续闯关'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _CompassArtwork(
                key: const ValueKey('hero-compass'),
                size: artworkSize,
                chapter: level.chapter,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CompassArtwork extends StatelessWidget {
  const _CompassArtwork({super.key, required this.size, required this.chapter});

  final double size;
  final int chapter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CompassPainter(chapter)),
    );
  }
}

class _CompassPainter extends CustomPainter {
  const _CompassPainter(this.chapter);

  final int chapter;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      size.width * 0.42,
      Paint()..color = AdventureColors.teal.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      center,
      size.width * 0.3,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final star = Path();
    for (var index = 0; index < 8; index++) {
      final angle = index * 3.1415926 / 4;
      final radius = index.isEven ? size.width * 0.34 : size.width * 0.13;
      final point = center + Offset.fromDirection(angle, radius);
      if (index == 0) {
        star.moveTo(point.dx, point.dy);
      } else {
        star.lineTo(point.dx, point.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = AdventureColors.sunshine);
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$chapter',
        style: const TextStyle(
          color: AdventureColors.ink,
          fontSize: 24,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.chapter != chapter;
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({
    required this.date,
    required this.completed,
    required this.onTap,
  });

  final DateTime date;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _ActionCard(
      color: AdventureColors.sunshine,
      icon: completed ? Icons.check_circle_rounded : Icons.wb_sunny_rounded,
      title: completed ? '今日已打卡' : '每日一题',
      subtitle: '${date.month} 月 ${date.day} 日 · 每天一张新藏宝图',
      badge: completed ? '完成' : '挑战',
      onTap: onTap,
    );
  }
}

class _PracticeCard extends StatelessWidget {
  const _PracticeCard({required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return _ActionCard(
      color: AdventureColors.mint,
      icon: Icons.tune_rounded,
      title: '自由练习',
      subtitle: compact ? '自选玩法' : '3×3 到 9×9，按喜欢的方式练习',
      onTap: onTap,
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return _ActionCard(
      color: AdventureColors.lavender,
      icon: Icons.map_rounded,
      title: '冒险地图',
      subtitle: compact ? '30 个关卡' : '5 大章节，30 个可复现挑战',
      onTap: onTap,
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 148),
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.72),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AdventureColors.ink, size: 27),
                const Spacer(),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.68),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: TextStyle(
                color: AdventureColors.ink.withValues(alpha: 0.66),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParentNote extends StatelessWidget {
  const _ParentNote({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFECE1CF)),
        ),
        child: const Row(
          children: [
            CircleAvatar(
              backgroundColor: AdventureColors.peach,
              child: Icon(
                Icons.family_restroom_rounded,
                color: AdventureColors.coralDark,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('给家长的小窗', style: TextStyle(fontWeight: FontWeight.w900)),
                  SizedBox(height: 3),
                  Text(
                    '查看连胜、最佳用时，也可调整提示、音效与震动。',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

class _PracticeSheet extends StatefulWidget {
  const _PracticeSheet();

  @override
  State<_PracticeSheet> createState() => _PracticeSheetState();
}

class _PracticeSheetState extends State<_PracticeSheet> {
  var _size = 4;
  var _mode = ModeKey.addSubtract;
  var _difficulty = DifficultyKey.easy;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 22,
          right: 22,
          bottom: 22 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeading(eyebrow: 'PRACTICE', title: '组装你的练习关'),
            const SizedBox(height: 22),
            const Text('棋盘大小', style: TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var size = 3; size <= 9; size++)
                  ChoiceChip(
                    label: Text('$size×$size'),
                    selected: _size == size,
                    onSelected: (_) => setState(() => _size = size),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('运算模式', style: TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            SegmentedButton<ModeKey>(
              showSelectedIcon: false,
              segments: [
                for (final mode in ModeKey.values)
                  ButtonSegment(value: mode, label: Text(mode.shortLabel)),
              ],
              selected: {_mode},
              onSelectionChanged: (value) =>
                  setState(() => _mode = value.first),
            ),
            const SizedBox(height: 20),
            const Text('难度', style: TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            SegmentedButton<DifficultyKey>(
              showSelectedIcon: false,
              segments: [
                for (final difficulty in DifficultyKey.values)
                  ButtonSegment(
                    value: difficulty,
                    label: Text(difficulty.label),
                  ),
              ],
              selected: {_difficulty},
              onSelectionChanged: (value) =>
                  setState(() => _difficulty = value.first),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                final level = LevelSpec.practice(
                  size: _size,
                  mode: _mode,
                  difficulty: _difficulty,
                );
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => GameScreen(level: level),
                  ),
                );
              },
              icon: const Icon(Icons.rocket_launch_rounded),
              label: const Text('生成并出发'),
            ),
          ],
        ),
      ),
    );
  }
}
