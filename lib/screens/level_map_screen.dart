import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/level_catalog.dart';
import '../theme/app_theme.dart';
import '../widgets/adventure_widgets.dart';
import 'game_screen.dart';

class LevelMapScreen extends StatelessWidget {
  const LevelMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('冒险地图'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: StatPill(
                icon: Icons.star_rounded,
                label: '总星星',
                value: '${controller.totalStars}',
              ),
            ),
          ),
        ],
      ),
      body: AdventureBackground(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
          itemCount: LevelCatalog.chapters.length,
          separatorBuilder: (_, _) => const SizedBox(height: 18),
          itemBuilder: (context, chapterIndex) {
            final chapter = LevelCatalog.chapters[chapterIndex];
            final levels = LevelCatalog.levels
                .where((level) => level.chapter == chapter.number)
                .toList();
            return _ChapterCard(
              chapter: chapter,
              levels: levels,
              controller: controller,
            );
          },
        ),
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    required this.chapter,
    required this.levels,
    required this.controller,
  });

  final ChapterSpec chapter;
  final List<LevelSpec> levels;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final chapterStars = levels.fold(
      0,
      (total, level) => total + controller.starsFor(level.id),
    );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: chapter.color.withValues(alpha: 0.45),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: chapter.color.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(chapter.icon, color: AdventureColors.ink, size: 29),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '第 ${chapter.number} 章 · ${chapter.title}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      chapter.subtitle,
                      style: TextStyle(
                        color: AdventureColors.ink.withValues(alpha: 0.62),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$chapterStars/18 ★',
                style: const TextStyle(
                  color: AdventureColors.coralDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 20) / 3;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final level in levels)
                    SizedBox(
                      width: itemWidth,
                      child: _LevelNode(
                        level: level,
                        unlocked: controller.isLevelUnlocked(
                          LevelCatalog.levels.indexOf(level),
                        ),
                        stars: controller.starsFor(level.id),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.level,
    required this.unlocked,
    required this.stars,
  });

  final LevelSpec level;
  final bool unlocked;
  final int stars;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: () {
        if (!unlocked) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('先完成前一关，就能点亮这里啦！')));
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => GameScreen(level: level)),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
        decoration: BoxDecoration(
          color: unlocked ? AdventureColors.paper : const Color(0xFFECEBE7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: unlocked ? const Color(0xFFE8DECD) : const Color(0xFFD9D8D4),
          ),
        ),
        child: Column(
          children: [
            Icon(
              unlocked
                  ? stars > 0
                        ? Icons.flag_circle_rounded
                        : Icons.explore_rounded
                  : Icons.lock_rounded,
              color: unlocked ? AdventureColors.coral : const Color(0xFFAAA9A5),
              size: 28,
            ),
            const SizedBox(height: 5),
            Text(
              '${level.stage}. ${level.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 3),
            StarRow(stars: stars, size: 14),
          ],
        ),
      ),
    );
  }
}
