import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/adventure_widgets.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('成就与家长设置')),
      body: AdventureBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          children: [
            const SectionHeading(eyebrow: 'ACHIEVEMENTS', title: '每一步都算数'),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _AchievementTile(
                    icon: Icons.local_fire_department_rounded,
                    color: AdventureColors.coral,
                    value: '${controller.streakDays}',
                    label: '连续打卡天',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AchievementTile(
                    icon: Icons.flag_rounded,
                    color: AdventureColors.teal,
                    value: '${controller.clearedCount}',
                    label: '累计通关',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AchievementTile(
                    icon: Icons.star_rounded,
                    color: AdventureColors.sunshine,
                    value: '${controller.totalStars}',
                    label: '收集星星',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _BestTimesCard(bestTimes: controller.bestTimes),
            const SizedBox(height: 22),
            const SectionHeading(eyebrow: 'PARENT ZONE', title: '陪伴设置'),
            const SizedBox(height: 14),
            Card(
              child: Column(
                children: [
                  _SettingSwitch(
                    icon: Icons.volume_up_rounded,
                    title: '轻柔音效',
                    subtitle: '保留操作反馈，不打扰专注',
                    value: controller.settings.sound,
                    onChanged: (value) => controller.updateSettings(
                      controller.settings.copyWith(sound: value),
                    ),
                  ),
                  const Divider(height: 1, indent: 64),
                  _SettingSwitch(
                    icon: Icons.vibration_rounded,
                    title: '按键震动',
                    subtitle: '支持的手机上提供轻触反馈',
                    value: controller.settings.vibration,
                    onChanged: (value) => controller.updateSettings(
                      controller.settings.copyWith(vibration: value),
                    ),
                  ),
                  const Divider(height: 1, indent: 64),
                  _SettingSwitch(
                    icon: Icons.warning_amber_rounded,
                    title: '行列冲突提示',
                    subtitle: '重复数字会柔和标红，不直接判错',
                    value: controller.settings.conflictHints,
                    onChanged: (value) => controller.updateSettings(
                      controller.settings.copyWith(conflictHints: value),
                    ),
                  ),
                  const Divider(height: 1, indent: 64),
                  _SettingSwitch(
                    icon: Icons.lightbulb_rounded,
                    title: '新手笼子小帮手',
                    subtitle: '游戏中显示符合目标的数字组合',
                    value: controller.settings.cageHelper,
                    onChanged: (value) => controller.updateSettings(
                      controller.settings.copyWith(cageHelper: value),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AdventureColors.blueMist,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_rounded, color: AdventureColors.ink),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '全程离线：题目、进度与设置都只保存在这台设备上，不收集孩子信息。',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(icon, color: AdventureColors.ink, size: 27),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _BestTimesCard extends StatelessWidget {
  const _BestTimesCard({required this.bestTimes});

  final Map<int, int> bestTimes;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('各尺寸最佳用时', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 15),
            for (var size = 3; size <= 9; size++) ...[
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AdventureColors.cageFills[(size - 3) % 6],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$size',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$size×$size',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Text(
                    bestTimes[size] == null
                        ? '等待首次通关'
                        : formatDuration(bestTimes[size]!),
                    style: TextStyle(
                      color: bestTimes[size] == null
                          ? AdventureColors.ink.withValues(alpha: 0.45)
                          : AdventureColors.coralDark,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              if (size < 9) const Divider(height: 15),
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      secondary: Icon(icon, color: AdventureColors.coralDark),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
