import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum ModeKey { addOnly, addSubtract, mixed, hidden }

enum DifficultyKey { easy, medium, hard }

extension ModeKeyLabel on ModeKey {
  String get label => switch (this) {
    ModeKey.addOnly => '仅加法',
    ModeKey.addSubtract => '加减法',
    ModeKey.mixed => '四则混合',
    ModeKey.hidden => '盲算挑战',
  };

  String get shortLabel => switch (this) {
    ModeKey.addOnly => '＋',
    ModeKey.addSubtract => '＋－',
    ModeKey.mixed => '＋－×÷',
    ModeKey.hidden => '？',
  };
}

extension DifficultyKeyLabel on DifficultyKey {
  String get label => switch (this) {
    DifficultyKey.easy => '轻松',
    DifficultyKey.medium => '进阶',
    DifficultyKey.hard => '烧脑',
  };
}

class LevelSpec {
  const LevelSpec({
    required this.id,
    required this.chapter,
    required this.stage,
    required this.title,
    required this.size,
    required this.mode,
    required this.difficulty,
    required this.seed,
    required this.targetSeconds,
    this.isPractice = false,
  });

  final String id;
  final int chapter;
  final int stage;
  final String title;
  final int size;
  final ModeKey mode;
  final DifficultyKey difficulty;
  final int seed;
  final int targetSeconds;
  final bool isPractice;

  Map<String, Object> toJson() => {
    'id': id,
    'chapter': chapter,
    'stage': stage,
    'title': title,
    'size': size,
    'mode': mode.name,
    'difficulty': difficulty.name,
    'seed': seed,
    'targetSeconds': targetSeconds,
    'isPractice': isPractice,
  };

  factory LevelSpec.fromJson(Map<String, Object?> json) => LevelSpec(
    id: json['id']! as String,
    chapter: (json['chapter']! as num).toInt(),
    stage: (json['stage']! as num).toInt(),
    title: json['title']! as String,
    size: (json['size']! as num).toInt(),
    mode: ModeKey.values.byName(json['mode']! as String),
    difficulty: DifficultyKey.values.byName(json['difficulty']! as String),
    seed: (json['seed']! as num).toInt(),
    targetSeconds: (json['targetSeconds']! as num).toInt(),
    isPractice: json['isPractice'] as bool? ?? false,
  );

  factory LevelSpec.practice({
    required int size,
    required ModeKey mode,
    required DifficultyKey difficulty,
  }) {
    final now = DateTime.now().microsecondsSinceEpoch;
    return LevelSpec(
      id: 'practice-$now',
      chapter: 0,
      stage: 0,
      title: '自由练习',
      size: size,
      mode: mode,
      difficulty: difficulty,
      seed: now,
      targetSeconds: size * size * 12,
      isPractice: true,
    );
  }

  factory LevelSpec.daily(DateTime date) {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    return LevelSpec(
      id: 'daily-$seed',
      chapter: 0,
      stage: 0,
      title: '每日一题',
      size: 5 + seed % 2,
      mode: ModeKey.values[1 + seed % 3],
      difficulty: DifficultyKey.medium,
      seed: seed,
      targetSeconds: 420,
    );
  }
}

class ChapterSpec {
  const ChapterSpec({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final int number;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
}

abstract final class LevelCatalog {
  static const chapters = <ChapterSpec>[
    ChapterSpec(
      number: 1,
      title: '加法小岛',
      subtitle: '用加法搭起第一座数字桥',
      icon: Icons.sailing_rounded,
      color: AdventureColors.sky,
    ),
    ChapterSpec(
      number: 2,
      title: '加减森林',
      subtitle: '沿着加减线索找到林间小路',
      icon: Icons.park_rounded,
      color: AdventureColors.teal,
    ),
    ChapterSpec(
      number: 3,
      title: '四则城堡',
      subtitle: '让四种运算一起打开城门',
      icon: Icons.castle_rounded,
      color: AdventureColors.violet,
    ),
    ChapterSpec(
      number: 4,
      title: '算独高峰',
      subtitle: '在 6×6 雪线挑战更长推理链',
      icon: Icons.landscape_rounded,
      color: AdventureColors.coral,
    ),
    ChapterSpec(
      number: 5,
      title: '盲算殿堂',
      subtitle: '隐藏运算符，只靠数字关系破题',
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFFF0A43B),
    ),
  ];

  static final levels = List<LevelSpec>.unmodifiable(
    List.generate(30, (index) {
      final chapter = index ~/ 6 + 1;
      final stage = index % 6 + 1;
      final size = switch (chapter) {
        1 => 3,
        2 => 4,
        3 => stage <= 3 ? 4 : 5,
        4 => 6,
        _ => stage <= 3 ? 5 : 6,
      };
      final mode = switch (chapter) {
        1 => ModeKey.addOnly,
        2 => ModeKey.addSubtract,
        3 || 4 => ModeKey.mixed,
        _ => ModeKey.hidden,
      };
      final difficulty = switch (stage) {
        1 || 2 => DifficultyKey.easy,
        3 || 4 => DifficultyKey.medium,
        _ => DifficultyKey.hard,
      };
      return LevelSpec(
        id: 'level-${(index + 1).toString().padLeft(2, '0')}',
        chapter: chapter,
        stage: stage,
        title: _stageTitles[chapter - 1][stage - 1],
        size: size,
        mode: mode,
        difficulty: difficulty,
        seed: 104729 + index * 7919,
        targetSeconds:
            size * size * (difficulty == DifficultyKey.easy ? 9 : 13),
      );
    }),
  );

  static const _stageTitles = <List<String>>[
    ['贝壳初见', '椰林脚印', '数字渡船', '潮汐宝箱', '珊瑚迷踪', '灯塔之星'],
    ['芽芽小径', '松果暗号', '萤火岔路', '树屋谜笺', '古木回声', '森林徽章'],
    ['城门机关', '石桥卫兵', '塔楼齿轮', '宴会密令', '皇冠谜室', '金色王座'],
    ['山脚热身', '云梯转弯', '冰川算式', '风暴营地', '星空脊线', '峰顶旗帜'],
    ['无符之门', '静默长廊', '镜面数字', '星图密室', '大师试炼', '智慧殿堂'],
  ];
}
