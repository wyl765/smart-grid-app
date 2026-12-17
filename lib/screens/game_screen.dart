import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/level_catalog.dart';
import '../engine/generator.dart';
import '../engine/hint_engine.dart';
import '../engine/models.dart';
import '../engine/solver.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/adventure_widgets.dart';
import '../widgets/puzzle_board.dart';
import '../widgets/victory_dialog.dart';
import 'level_map_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.level,
    this.dailyDate,
    this.resumeData,
  });

  final LevelSpec level;
  final String? dailyDate;
  final Map<String, Object?>? resumeData;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  _GamePuzzleView? _puzzle;
  List<List<int>> _values = [];
  final Map<GridCell, Set<int>> _notes = {};
  final List<_Move> _history = [];
  final SoundService _sound = SoundService();
  Set<GridCell> _hintCells = {};
  Set<int> _completedCages = {};
  final Set<int> _glowingCages = {};
  GridCell _selected = const GridCell(0, 0);
  Timer? _timer;
  var _elapsed = 0;
  var _hints = 0;
  var _noteMode = false;
  var _paused = false;
  var _loading = true;
  var _completed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPuzzle();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadPuzzle() async {
    try {
      final puzzle = await _generatePuzzle(widget.level);
      if (!mounted) return;
      setState(() {
        _puzzle = puzzle;
        _values = List.generate(
          puzzle.size,
          (_) => List<int>.filled(puzzle.size, 0),
        );
        _restoreProgress(widget.resumeData);
        _completedCages = _solvedCageIndices();
        _loading = false;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && !_paused && !_completed) {
          setState(() => _elapsed++);
          if (_elapsed % 5 == 0) _saveProgress();
        }
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '这张地图暂时没有画好，请返回后再试。\n$error';
        _loading = false;
      });
    }
  }

  Future<_GamePuzzleView> _generatePuzzle(LevelSpec level) async {
    final generator = PuzzleGenerator(seed: level.seed);
    final generated = level.size >= 7
        ? await generator.generateAsync(
            size: level.size,
            difficulty: _engineDifficulty(level.difficulty),
            mode: _engineMode(level.mode),
          )
        : generator.generate(
            size: level.size,
            difficulty: _engineDifficulty(level.difficulty),
            mode: _engineMode(level.mode),
          );
    return _GamePuzzleView(
      enginePuzzle: generated,
      size: generated.size,
      cages: [
        for (final (index, cage) in generated.cages.indexed)
          BoardCageView(
            cells: [
              for (final cell in cage.cells) GridCell(cell.row, cell.column),
            ],
            label: '${cage.target}${_operatorSymbol(cage.operator)}',
            colorIndex: index,
          ),
      ],
      solution: generated.solution,
    );
  }

  PuzzleMode _engineMode(ModeKey mode) => switch (mode) {
    ModeKey.addOnly => PuzzleMode.addOnly,
    ModeKey.addSubtract => PuzzleMode.addSubtract,
    ModeKey.mixed => PuzzleMode.mixed,
    ModeKey.hidden => PuzzleMode.hidden,
  };

  PuzzleDifficulty _engineDifficulty(DifficultyKey difficulty) =>
      switch (difficulty) {
        DifficultyKey.easy => PuzzleDifficulty.easy,
        DifficultyKey.medium => PuzzleDifficulty.medium,
        DifficultyKey.hard => PuzzleDifficulty.hard,
      };

  String _operatorSymbol(CageOperator operator) => switch (operator) {
    CageOperator.add => '＋',
    CageOperator.subtract => '－',
    CageOperator.multiply => '×',
    CageOperator.divide => '÷',
    CageOperator.single || CageOperator.hidden => '',
  };

  void _restoreProgress(Map<String, Object?>? data) {
    if (data == null || data['levelId'] != widget.level.id) return;
    final savedValues = data['values'];
    if (savedValues is List && savedValues.length == widget.level.size) {
      _values = [
        for (final row in savedValues)
          [for (final value in row as List) (value as num).toInt()],
      ];
    }
    final savedNotes = data['notes'];
    if (savedNotes is Map) {
      for (final entry in savedNotes.entries) {
        final parts = '${entry.key}'.split(',');
        if (parts.length != 2) continue;
        _notes[GridCell(int.parse(parts[0]), int.parse(parts[1]))] = {
          for (final value in entry.value as List) (value as num).toInt(),
        };
      }
    }
    _elapsed = (data['elapsed'] as num?)?.toInt() ?? 0;
    _hints = (data['hints'] as num?)?.toInt() ?? 0;
  }

  Set<GridCell> get _conflicts {
    final conflicts = <GridCell>{};
    final settings = AppScope.of(context).settings;
    if (!settings.conflictHints || _puzzle == null) return conflicts;
    for (var index = 0; index < _puzzle!.size; index++) {
      _collectDuplicates([
        for (var column = 0; column < _puzzle!.size; column++)
          GridCell(index, column),
      ], conflicts);
      _collectDuplicates([
        for (var row = 0; row < _puzzle!.size; row++) GridCell(row, index),
      ], conflicts);
    }
    return conflicts;
  }

  void _collectDuplicates(List<GridCell> cells, Set<GridCell> conflicts) {
    final positionsByValue = <int, List<GridCell>>{};
    for (final cell in cells) {
      final value = _values[cell.row][cell.column];
      if (value == 0) continue;
      positionsByValue.putIfAbsent(value, () => []).add(cell);
    }
    for (final positions in positionsByValue.values) {
      if (positions.length > 1) conflicts.addAll(positions);
    }
  }

  void _inputNumber(int number) {
    if (_paused || _completed || _puzzle == null) return;
    final previousValue = _values[_selected.row][_selected.column];
    final previousNotes = Set<int>.from(_notes[_selected] ?? const {});
    _history.add(
      _Move(
        cell: _selected,
        previousValue: previousValue,
        previousNotes: previousNotes,
      ),
    );
    setState(() {
      _hintCells = {};
      if (_noteMode) {
        _values[_selected.row][_selected.column] = 0;
        final cellNotes = _notes.putIfAbsent(_selected, () => <int>{});
        cellNotes.contains(number)
            ? cellNotes.remove(number)
            : cellNotes.add(number);
      } else {
        _values[_selected.row][_selected.column] = number;
        _notes.remove(_selected);
        _removePeerNote(number, _selected);
      }
    });
    _playFeedback(
      _noteMode ? GameSound.note : GameSound.number,
      number: number,
      haptic: _HapticKind.selection,
    );
    if (!_noteMode &&
        AppScope.of(context).settings.conflictHints &&
        _hasConflictAt(_selected)) {
      _playFeedback(GameSound.conflict, haptic: _HapticKind.warning);
    }
    _refreshCageCompletion();
    _saveProgress();
    _checkWin();
  }

  void _removePeerNote(int number, GridCell source) {
    for (var index = 0; index < widget.level.size; index++) {
      _notes[GridCell(source.row, index)]?.remove(number);
      _notes[GridCell(index, source.column)]?.remove(number);
    }
  }

  void _erase() {
    if (_paused || _completed) return;
    final value = _values[_selected.row][_selected.column];
    final notes = Set<int>.from(_notes[_selected] ?? const {});
    if (value == 0 && notes.isEmpty) return;
    _history.add(
      _Move(cell: _selected, previousValue: value, previousNotes: notes),
    );
    setState(() {
      _values[_selected.row][_selected.column] = 0;
      _notes.remove(_selected);
    });
    _playFeedback(GameSound.rebound, haptic: _HapticKind.light);
    _refreshCageCompletion();
    _saveProgress();
  }

  void _undo() {
    if (_history.isEmpty || _paused || _completed) return;
    final move = _history.removeLast();
    setState(() {
      _selected = move.cell;
      _values[move.cell.row][move.cell.column] = move.previousValue;
      if (move.previousNotes.isEmpty) {
        _notes.remove(move.cell);
      } else {
        _notes[move.cell] = Set<int>.from(move.previousNotes);
      }
    });
    _playFeedback(GameSound.rebound, haptic: _HapticKind.light);
    _refreshCageCompletion();
    _saveProgress();
  }

  Future<void> _showHint() async {
    if (_puzzle == null || _paused) return;
    _playFeedback(GameSound.magic, haptic: _HapticKind.light);
    final hint = const HintEngine().nextHint(_synchronizedEnginePuzzle());
    if (hint == null) return;
    final highlighted = {
      for (final cell in hint.highlightedCells) GridCell(cell.row, cell.column),
    };
    setState(() {
      _hintCells = highlighted;
      if (highlighted.isNotEmpty) _selected = highlighted.first;
      _hints++;
    });
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.lightbulb_rounded,
          color: AdventureColors.sunshine,
          size: 38,
        ),
        title: const Text('探险向导这样想'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(hint.explanation),
            if (hint.candidates.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                children: [
                  for (final candidate in hint.candidates)
                    Chip(label: Text('$candidate')),
                ],
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('我来试试'),
          ),
        ],
      ),
    );
    _saveProgress();
  }

  void _showCageHelper() {
    if (_puzzle == null || _paused) return;
    _playFeedback(GameSound.magic, haptic: _HapticKind.light);
    final viewCage = _puzzle!.cages.firstWhere(
      (candidate) => candidate.cells.contains(_selected),
    );
    final enginePuzzle = _synchronizedEnginePuzzle();
    final engineCage = enginePuzzle.cageAt(
      CellPosition(_selected.row, _selected.column),
    );
    final combinations = const HintEngine().legalCombinations(
      enginePuzzle,
      engineCage,
    );
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeading(eyebrow: 'CAGE HELPER', title: '笼子小帮手'),
                const SizedBox(height: 12),
                Text(
                  '目标 ${viewCage.label} · ${viewCage.cells.length} 格',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    if (combinations.isEmpty)
                      const Chip(label: Text('当前没有合法组合，请检查已填数字'))
                    else
                      for (final combination in combinations)
                        Chip(
                          avatar: const Icon(Icons.calculate_rounded, size: 17),
                          label: Text(combination.join('、')),
                        ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '这些组合只告诉你“可能有哪些数字”，还要结合同行同列继续排除。',
                  style: TextStyle(
                    color: AdventureColors.ink.withValues(alpha: 0.62),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Puzzle _synchronizedEnginePuzzle() {
    final puzzle = _puzzle!.enginePuzzle;
    for (var row = 0; row < puzzle.size; row++) {
      for (var column = 0; column < puzzle.size; column++) {
        final value = _values[row][column];
        puzzle.playerState[row][column] = value == 0 ? null : value;
        puzzle.notes[row][column]
          ..clear()
          ..addAll(_notes[GridCell(row, column)] ?? const {});
      }
    }
    return puzzle;
  }

  Future<void> _checkWin() async {
    if (_puzzle == null || _completed) return;
    for (var row = 0; row < _puzzle!.size; row++) {
      for (var column = 0; column < _puzzle!.size; column++) {
        if (_values[row][column] != _puzzle!.solution[row][column]) return;
      }
    }
    _completed = true;
    _timer?.cancel();
    _playFeedback(GameSound.victory, haptic: _HapticKind.success);
    final stars = _earnedStars;
    final controller = AppScope.of(context);
    await controller.recordWin(
      levelId: widget.level.id,
      size: widget.level.size,
      seconds: _elapsed,
      hints: _hints,
      targetSeconds: widget.level.targetSeconds,
      dailyDate: widget.dailyDate,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => VictoryDialog(
        stars: stars,
        seconds: _elapsed,
        hints: _hints,
        hasNext: _nextLevel != null,
        onNext: () {
          Navigator.pop(context);
          final next = _nextLevel;
          if (next == null) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          } else {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => GameScreen(level: next)),
            );
          }
        },
        onMap: () {
          Navigator.pop(context);
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const LevelMapScreen()),
          );
        },
      ),
    );
  }

  int get _earnedStars => _hints == 0 && _elapsed <= widget.level.targetSeconds
      ? 3
      : _hints <= 2 && _elapsed <= widget.level.targetSeconds * 2
      ? 2
      : 1;

  LevelSpec? get _nextLevel {
    final index = LevelCatalog.levels.indexWhere(
      (level) => level.id == widget.level.id,
    );
    if (index < 0 || index >= LevelCatalog.levels.length - 1) return null;
    return LevelCatalog.levels[index + 1];
  }

  void _selectCell(GridCell cell) {
    if (_paused || _completed) return;
    setState(() => _selected = cell);
    _playFeedback(GameSound.select, haptic: _HapticKind.selection);
  }

  bool _hasConflictAt(GridCell cell) {
    final value = _values[cell.row][cell.column];
    if (value == 0) return false;
    for (var index = 0; index < widget.level.size; index++) {
      if (index != cell.column && _values[cell.row][index] == value) {
        return true;
      }
      if (index != cell.row && _values[index][cell.column] == value) {
        return true;
      }
    }
    return false;
  }

  Set<int> _solvedCageIndices() {
    final puzzle = _puzzle;
    if (puzzle == null || _values.isEmpty) return {};
    final solved = <int>{};
    for (
      var cageIndex = 0;
      cageIndex < puzzle.enginePuzzle.cages.length;
      cageIndex++
    ) {
      final cage = puzzle.enginePuzzle.cages[cageIndex];
      final values = <int>[];
      var complete = true;
      for (final cell in cage.cells) {
        final value = _values[cell.row][cell.column];
        if (value == 0) {
          complete = false;
          break;
        }
        values.add(value);
      }
      if (complete && cageValuesSatisfy(cage.operator, cage.target, values)) {
        solved.add(cageIndex);
      }
    }
    return solved;
  }

  void _refreshCageCompletion() {
    final solved = _solvedCageIndices();
    final newlySolved = solved.difference(_completedCages);
    setState(() {
      _completedCages = solved;
      _glowingCages.addAll(newlySolved);
    });
    for (final cageIndex in newlySolved) {
      _playFeedback(GameSound.cageComplete, haptic: _HapticKind.light);
      Timer(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        setState(() => _glowingCages.remove(cageIndex));
      });
    }
  }

  void _playFeedback(
    GameSound sound, {
    int number = 1,
    _HapticKind haptic = _HapticKind.none,
  }) {
    final settings = AppScope.of(context).settings;
    _sound.enabled = settings.sound;
    unawaited(_sound.play(sound, number: number));
    if (!settings.vibration) return;
    switch (haptic) {
      case _HapticKind.none:
        break;
      case _HapticKind.selection:
        HapticFeedback.selectionClick();
      case _HapticKind.light:
        HapticFeedback.lightImpact();
      case _HapticKind.warning:
        HapticFeedback.mediumImpact();
      case _HapticKind.success:
        HapticFeedback.heavyImpact();
    }
  }

  Future<void> _saveProgress() {
    if (_puzzle == null || _completed) return Future.value();
    return AppScope.of(context).saveActiveGame({
      'levelId': widget.level.id,
      'level': widget.level.toJson(),
      'dailyDate': widget.dailyDate ?? '',
      'values': _values,
      'notes': {
        for (final entry in _notes.entries)
          '${entry.key.row},${entry.key.column}': entry.value.toList(),
      },
      'elapsed': _elapsed,
      'hints': _hints,
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (_, _) => _saveProgress(),
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.level.title),
              Text(
                '${widget.level.size}×${widget.level.size} · ${widget.level.mode.label}',
                style: TextStyle(
                  color: AdventureColors.ink.withValues(alpha: 0.58),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: _paused ? '继续' : '暂停',
              onPressed: _loading
                  ? null
                  : () => setState(() => _paused = !_paused),
              icon: Icon(
                _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              ),
            ),
          ],
        ),
        body: AdventureBackground(
          child: _loading
              ? const _LoadingPuzzle()
              : _error != null
              ? _ErrorPuzzle(message: _error!)
              : _buildGame(context),
        ),
      ),
    );
  }

  Widget _buildGame(BuildContext context) {
    final puzzle = _puzzle!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;
        final board = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusStrip(elapsed: _elapsed, hints: _hints, noteMode: _noteMode),
            const SizedBox(height: 12),
            PuzzleBoard(
              size: puzzle.size,
              cages: puzzle.cages,
              values: _values,
              notes: _notes,
              selected: _selected,
              conflicts: _conflicts,
              hintCells: _hintCells,
              glowingCages: _glowingCages,
              onSelect: _selectCell,
            ),
          ],
        );
        final controls = _GameControls(
          size: puzzle.size,
          noteMode: _noteMode,
          canUndo: _history.isNotEmpty,
          helperEnabled: AppScope.of(context).settings.cageHelper,
          onNumber: _inputNumber,
          onToggleNotes: () => setState(() => _noteMode = !_noteMode),
          onUndo: _undo,
          onErase: _erase,
          onHint: _showHint,
          onHelper: _showCageHelper,
        );
        return Stack(
          children: [
            if (wide)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1050),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(26, 12, 26, 28),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 6, child: board),
                        const SizedBox(width: 28),
                        Expanded(flex: 4, child: controls),
                      ],
                    ),
                  ),
                ),
              )
            else
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  children: [board, const SizedBox(height: 14), controls],
                ),
              ),
            if (_paused)
              Positioned.fill(
                child: ColoredBox(
                  color: AdventureColors.ink.withValues(alpha: 0.86),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.explore_off_rounded,
                          color: AdventureColors.sunshine,
                          size: 58,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          '探险暂停中',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => setState(() => _paused = false),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('继续探索'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.elapsed,
    required this.hints,
    required this.noteMode,
  });

  final int elapsed;
  final int hints;
  final bool noteMode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        StatPill(
          icon: Icons.timer_outlined,
          label: '用时',
          value: formatDuration(elapsed),
          color: AdventureColors.sky,
        ),
        const SizedBox(width: 8),
        StatPill(
          icon: Icons.lightbulb_outline_rounded,
          label: '提示',
          value: '$hints',
          color: AdventureColors.sunshine,
        ),
        const Spacer(),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: noteMode ? AdventureColors.violet : Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Text(
            noteMode ? '草稿中' : '填数字',
            style: TextStyle(
              color: noteMode ? Colors.white : AdventureColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _GameControls extends StatelessWidget {
  const _GameControls({
    required this.size,
    required this.noteMode,
    required this.canUndo,
    required this.helperEnabled,
    required this.onNumber,
    required this.onToggleNotes,
    required this.onUndo,
    required this.onErase,
    required this.onHint,
    required this.onHelper,
  });

  final int size;
  final bool noteMode;
  final bool canUndo;
  final bool helperEnabled;
  final ValueChanged<int> onNumber;
  final VoidCallback onToggleNotes;
  final VoidCallback onUndo;
  final VoidCallback onErase;
  final VoidCallback onHint;
  final VoidCallback onHelper;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFEDE2D0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final spacing = 7.0;
              final columns = size <= 6 ? size : 5;
              final keyWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (var number = 1; number <= size; number++)
                    SizedBox(
                      width: keyWidth,
                      height: 51,
                      child: FilledButton(
                        key: ValueKey('number-$number'),
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor:
                              AdventureColors.cageFills[(number - 1) %
                                  AdventureColors.cageFills.length],
                          foregroundColor: AdventureColors.ink,
                        ),
                        onPressed: () => onNumber(number),
                        child: Text(
                          '$number',
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _ToolButton(
                icon: Icons.edit_note_rounded,
                label: '草稿',
                active: noteMode,
                onTap: onToggleNotes,
              ),
              _ToolButton(
                icon: Icons.undo_rounded,
                label: '撤销',
                enabled: canUndo,
                onTap: onUndo,
              ),
              _ToolButton(
                icon: Icons.backspace_outlined,
                label: '擦除',
                onTap: onErase,
              ),
              _ToolButton(
                icon: Icons.lightbulb_outline_rounded,
                label: '提示',
                onTap: onHint,
              ),
              if (helperEnabled)
                _ToolButton(
                  icon: Icons.calculate_outlined,
                  label: '笼子',
                  onTap: onHelper,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 52,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? AdventureColors.violet.withValues(alpha: 0.2) : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: enabled
                  ? active
                        ? AdventureColors.violet
                        : AdventureColors.ink
                  : const Color(0xFFB8B8B8),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: enabled ? AdventureColors.ink : const Color(0xFFB8B8B8),
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingPuzzle extends StatelessWidget {
  const _LoadingPuzzle();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              color: AdventureColors.coral,
              strokeWidth: 5,
            ),
          ),
          SizedBox(height: 16),
          Text('正在铺开数字藏宝图……', style: TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _ErrorPuzzle extends StatelessWidget {
  const _ErrorPuzzle({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.map_outlined,
              size: 56,
              color: AdventureColors.coral,
            ),
            const SizedBox(height: 14),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('返回主城'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GamePuzzleView {
  const _GamePuzzleView({
    required this.enginePuzzle,
    required this.size,
    required this.cages,
    required this.solution,
  });

  final Puzzle enginePuzzle;
  final int size;
  final List<BoardCageView> cages;
  final List<List<int>> solution;
}

class _Move {
  const _Move({
    required this.cell,
    required this.previousValue,
    required this.previousNotes,
  });

  final GridCell cell;
  final int previousValue;
  final Set<int> previousNotes;
}

enum _HapticKind { none, selection, light, warning, success }
