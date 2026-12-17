import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.sound = true,
    this.vibration = true,
    this.conflictHints = true,
    this.cageHelper = true,
  });

  final bool sound;
  final bool vibration;
  final bool conflictHints;
  final bool cageHelper;

  AppSettings copyWith({
    bool? sound,
    bool? vibration,
    bool? conflictHints,
    bool? cageHelper,
  }) {
    return AppSettings(
      sound: sound ?? this.sound,
      vibration: vibration ?? this.vibration,
      conflictHints: conflictHints ?? this.conflictHints,
      cageHelper: cageHelper ?? this.cageHelper,
    );
  }

  Map<String, Object> toJson() => {
    'sound': sound,
    'vibration': vibration,
    'conflictHints': conflictHints,
    'cageHelper': cageHelper,
  };

  factory AppSettings.fromJson(Map<String, Object?> json) => AppSettings(
    sound: json['sound'] as bool? ?? true,
    vibration: json['vibration'] as bool? ?? true,
    conflictHints: json['conflictHints'] as bool? ?? true,
    cageHelper: json['cageHelper'] as bool? ?? true,
  );
}

class AppController extends ChangeNotifier {
  AppController(this._preferences);

  static const _settingsKey = 'settings.v1';
  static const _starsKey = 'levelStars.v1';
  static const _bestTimesKey = 'bestTimes.v1';
  static const _dailyKey = 'dailyCompleted.v1';
  static const _streakKey = 'streakDays.v1';
  static const _clearedKey = 'clearedCount.v1';
  static const _activeGameKey = 'activeGame.v1';

  final SharedPreferences _preferences;
  AppSettings settings = const AppSettings();
  Map<String, int> stars = {};
  Map<int, int> bestTimes = {};
  Set<String> dailyCompleted = {};
  int streakDays = 0;
  int clearedCount = 0;
  Map<String, Object?>? activeGame;

  void load() {
    settings = AppSettings.fromJson(
      _decodeMap(_preferences.getString(_settingsKey)),
    );
    stars = _decodeMap(_preferences.getString(_starsKey))
        .map((key, value) => MapEntry(key, (value as num).toInt()));
    bestTimes = _decodeMap(_preferences.getString(_bestTimesKey))
        .map((key, value) => MapEntry(int.parse(key), (value as num).toInt()));
    dailyCompleted = _preferences.getStringList(_dailyKey)?.toSet() ?? {};
    streakDays = _preferences.getInt(_streakKey) ?? 0;
    clearedCount = _preferences.getInt(_clearedKey) ?? 0;
    final savedGame = _preferences.getString(_activeGameKey);
    activeGame = savedGame == null ? null : _decodeMap(savedGame);
  }

  int starsFor(String levelId) => stars[levelId] ?? 0;

  int get totalStars => stars.values.fold(0, (total, value) => total + value);

  bool isLevelUnlocked(int levelIndex) {
    if (levelIndex == 0) return true;
    return starsFor('level-${levelIndex.toString().padLeft(2, '0')}') > 0;
  }

  Future<void> updateSettings(AppSettings value) async {
    settings = value;
    notifyListeners();
    await _preferences.setString(_settingsKey, jsonEncode(value.toJson()));
  }

  Future<void> recordWin({
    required String levelId,
    required int size,
    required int seconds,
    required int hints,
    required int targetSeconds,
    String? dailyDate,
  }) async {
    final earnedStars = hints == 0 && seconds <= targetSeconds
        ? 3
        : hints <= 2 && seconds <= targetSeconds * 2
        ? 2
        : 1;
    final isCampaign = levelId.startsWith('level-');
    final wasNewCampaign = isCampaign && !stars.containsKey(levelId);
    if (isCampaign) {
      stars[levelId] = (stars[levelId] ?? 0) > earnedStars
          ? stars[levelId]!
          : earnedStars;
    }
    if (wasNewCampaign || !isCampaign) clearedCount++;
    final previousBest = bestTimes[size];
    if (previousBest == null || seconds < previousBest) {
      bestTimes[size] = seconds;
    }
    if (dailyDate != null && dailyCompleted.add(dailyDate)) {
      _updateDailyStreak(dailyDate);
    }
    activeGame = null;
    notifyListeners();
    await Future.wait([
      _preferences.setString(_starsKey, jsonEncode(stars)),
      _preferences.setString(
        _bestTimesKey,
        jsonEncode(
          bestTimes.map((key, value) => MapEntry(key.toString(), value)),
        ),
      ),
      _preferences.setStringList(_dailyKey, dailyCompleted.toList()),
      _preferences.setInt(_streakKey, streakDays),
      _preferences.setInt(_clearedKey, clearedCount),
      _preferences.remove(_activeGameKey),
    ]);
  }

  Future<void> saveActiveGame(Map<String, Object?> value) async {
    activeGame = value;
    await _preferences.setString(_activeGameKey, jsonEncode(value));
    notifyListeners();
  }

  Future<void> clearActiveGame() async {
    activeGame = null;
    await _preferences.remove(_activeGameKey);
    notifyListeners();
  }

  void _updateDailyStreak(String date) {
    final parsed = DateTime.parse(date);
    final previous = parsed.subtract(const Duration(days: 1));
    final previousKey = _dateKey(previous);
    streakDays = dailyCompleted.contains(previousKey) ? streakDays + 1 : 1;
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static Map<String, Object?> _decodeMap(String? value) {
    if (value == null || value.isEmpty) return {};
    return (jsonDecode(value) as Map<String, dynamic>).cast<String, Object?>();
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing from the widget tree');
    return scope!.notifier!;
  }
}
