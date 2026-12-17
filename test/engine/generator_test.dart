import 'package:flutter_test/flutter_test.dart';
import 'package:smart_grid_quest/data/level_catalog.dart';
import 'package:smart_grid_quest/engine/generator.dart';
import 'package:smart_grid_quest/engine/models.dart';
import 'package:smart_grid_quest/engine/solver.dart';

void main() {
  for (var size = 3; size <= 7; size++) {
    test('generates a valid unique connected size $size puzzle', () {
      final mode = size == 7
          ? PuzzleMode.hidden
          : PuzzleMode.values[(size - 3) % PuzzleMode.values.length];
      final puzzle = generatePuzzle(
        size: size,
        seed: 700 + size,
        difficulty: PuzzleDifficulty.medium,
        mode: mode,
      );

      _expectLatin(puzzle.solution);
      _expectValidCages(puzzle);
      expect(countSolutions(puzzle, limit: 2), 1);
      if (mode == PuzzleMode.hidden) {
        expect(
          puzzle.cages.where((cage) => cage.cells.length > 1),
          everyElement(
            predicate<Cage>((cage) => cage.operator == CageOperator.hidden),
          ),
        );
      }
    }, timeout: const Timeout(Duration(seconds: 30)));
  }

  test('same seed and options are deterministic', () {
    final first = generatePuzzle(
      size: 4,
      seed: 42,
      difficulty: PuzzleDifficulty.hard,
      mode: PuzzleMode.hidden,
    );
    final second = generatePuzzle(
      size: 4,
      seed: 42,
      difficulty: PuzzleDifficulty.hard,
      mode: PuzzleMode.hidden,
    );

    expect(second.toJson(), first.toJson());
  });

  test('贝壳初见 keeps singleton clues low and arithmetic cages meaningful', () {
    final level = LevelCatalog.levels.first;
    final puzzle = generatePuzzle(
      size: level.size,
      seed: level.seed,
      difficulty: _difficultyFor(level.difficulty),
      mode: _modeFor(level.mode),
    );

    expect(level.title, '贝壳初见');
    expect(_singleCageCount(puzzle), lessThanOrEqualTo(2));
    expect(
      puzzle.cages.where((cage) => cage.cells.length > 1),
      everyElement(
        predicate<Cage>(
          (cage) => cage.cells.length == 2 || cage.cells.length == 3,
        ),
      ),
    );
    expect(countSolutions(puzzle, limit: 2), 1);
  });

  test('all 30 campaign levels respect singleton caps and stay unique', () {
    for (final level in LevelCatalog.levels) {
      final puzzle = generatePuzzle(
        size: level.size,
        seed: level.seed,
        difficulty: _difficultyFor(level.difficulty),
        mode: _modeFor(level.mode),
      );
      final maxSingles = level.size <= 4 ? 2 : level.size * level.size ~/ 10;

      expect(
        _singleCageCount(puzzle),
        lessThanOrEqualTo(maxSingles),
        reason: '${level.id} ${level.title} singleton cap',
      );
      _expectLatin(puzzle.solution);
      _expectValidCages(puzzle);
      expect(
        countSolutions(puzzle, limit: 2),
        1,
        reason: '${level.id} ${level.title} uniqueness',
      );
    }
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('hidden-mode deterministic seed batch stays valid and unique', () {
    const cases = <({int size, int seed})>[
      (size: 3, seed: 301),
      (size: 3, seed: 302),
      (size: 5, seed: 501),
      (size: 5, seed: 502),
      (size: 6, seed: 601),
      (size: 6, seed: 602),
    ];

    for (final item in cases) {
      final puzzle = generatePuzzle(
        size: item.size,
        seed: item.seed,
        difficulty: PuzzleDifficulty.medium,
        mode: PuzzleMode.hidden,
      );
      _expectLatin(puzzle.solution);
      _expectValidCages(puzzle);
      expect(
        puzzle.cages.where((cage) => cage.cells.length > 1),
        everyElement(
          predicate<Cage>((cage) => cage.operator == CageOperator.hidden),
        ),
      );
      expect(
        countSolutions(puzzle, limit: 2),
        1,
        reason: 'size=${item.size}, seed=${item.seed}',
      );
    }
  });

  test('async generation returns a unique puzzle', () async {
    final puzzle = await generatePuzzleAsync(
      size: 3,
      seed: 99,
      mode: PuzzleMode.mixed,
    );
    expect(countSolutions(puzzle), 1);
  });

  test('async generation smoke test covers sizes 8 and 9', () async {
    for (final item in const <({int size, int seed})>[
      (size: 8, seed: 808),
      (size: 9, seed: 9090),
    ]) {
      final puzzle = await generatePuzzleAsync(
        size: item.size,
        seed: item.seed,
        difficulty: PuzzleDifficulty.easy,
        mode: PuzzleMode.hidden,
      );
      expect(puzzle.size, item.size);
      _expectLatin(puzzle.solution);
      _expectValidCages(puzzle);
      expect(countSolutions(puzzle, limit: 2), 1);
    }
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('supports the upper board-size bound', () {
    final puzzle = generatePuzzle(
      size: 9,
      seed: 909,
      difficulty: PuzzleDifficulty.hard,
      mode: PuzzleMode.hidden,
    );
    _expectLatin(puzzle.solution);
    _expectValidCages(puzzle);
    expect(countSolutions(puzzle), 1);
  });
}

PuzzleMode _modeFor(ModeKey mode) => switch (mode) {
  ModeKey.addOnly => PuzzleMode.addOnly,
  ModeKey.addSubtract => PuzzleMode.addSubtract,
  ModeKey.mixed => PuzzleMode.mixed,
  ModeKey.hidden => PuzzleMode.hidden,
};

PuzzleDifficulty _difficultyFor(DifficultyKey difficulty) =>
    switch (difficulty) {
      DifficultyKey.easy => PuzzleDifficulty.easy,
      DifficultyKey.medium => PuzzleDifficulty.medium,
      DifficultyKey.hard => PuzzleDifficulty.hard,
    };

int _singleCageCount(Puzzle puzzle) =>
    puzzle.cages.where((cage) => cage.cells.length == 1).length;

void _expectLatin(List<List<int>> grid) {
  final expected = {for (var value = 1; value <= grid.length; value++) value};
  for (var index = 0; index < grid.length; index++) {
    expect(grid[index].toSet(), expected);
    expect({for (final row in grid) row[index]}, expected);
  }
}

void _expectValidCages(Puzzle puzzle) {
  final covered = <CellPosition>{};
  expect(puzzle.cages.any((cage) => cage.cells.length > 1), isTrue);
  for (final cage in puzzle.cages) {
    expect(cage.cells.length, inInclusiveRange(1, 4));
    expect(_isConnected(cage.cells), isTrue);
    expect(covered.intersection(cage.cells.toSet()), isEmpty);
    covered.addAll(cage.cells);
    final values = [
      for (final cell in cage.cells) puzzle.solution[cell.row][cell.column],
    ];
    expect(
      cageValuesSatisfy(cage.operator, cage.target, values),
      isTrue,
      reason: 'Invalid ${cage.operator.name} cage ${cage.cells}',
    );
  }
  expect(covered, hasLength(puzzle.size * puzzle.size));
}

bool _isConnected(List<CellPosition> cells) {
  final pending = <CellPosition>[cells.first];
  final reached = <CellPosition>{cells.first};
  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    for (final candidate in cells) {
      final distance =
          (candidate.row - current.row).abs() +
          (candidate.column - current.column).abs();
      if (distance == 1 && reached.add(candidate)) {
        pending.add(candidate);
      }
    }
  }
  return reached.length == cells.length;
}
