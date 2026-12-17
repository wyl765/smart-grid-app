import 'dart:isolate';
import 'dart:math';

import 'models.dart';
import 'solver.dart';

enum PuzzleDifficulty { easy, medium, hard }

typedef Difficulty = PuzzleDifficulty;

enum PuzzleMode { addOnly, addSubtract, mixed, hidden }

typedef GeneratorMode = PuzzleMode;
typedef GenerationMode = PuzzleMode;

Puzzle generatePuzzle({
  required int size,
  int seed = 0,
  PuzzleDifficulty difficulty = PuzzleDifficulty.medium,
  PuzzleMode mode = PuzzleMode.mixed,
}) {
  return PuzzleGenerator(seed: seed)
      .generate(size: size, difficulty: difficulty, mode: mode);
}

Future<Puzzle> generatePuzzleAsync({
  required int size,
  int seed = 0,
  PuzzleDifficulty difficulty = PuzzleDifficulty.medium,
  PuzzleMode mode = PuzzleMode.mixed,
}) async {
  final json = await Isolate.run<Map<String, dynamic>>(
    () => generatePuzzle(
      size: size,
      seed: seed,
      difficulty: difficulty,
      mode: mode,
    ).toJson(),
  );
  return Puzzle.fromJson(json);
}

class PuzzleGenerator {
  const PuzzleGenerator({this.seed = 0});

  final int seed;

  Puzzle generate({
    required int size,
    PuzzleDifficulty difficulty = PuzzleDifficulty.medium,
    PuzzleMode mode = PuzzleMode.mixed,
  }) {
    if (size < 3 || size > 9) {
      throw RangeError.range(size, 3, 9, 'size');
    }

    final random = Random(seed);
    final maxSingles = _maxSingleCages(size);
    final attemptLimit = size <= 6 ? 96 : 48;
    for (var attempt = 0; attempt < attemptLimit; attempt++) {
      final solution = _latinSquare(size, random);
      final groups = _partition(size, difficulty, random);
      if (_singleGroupCount(groups) > maxSingles) {
        continue;
      }
      final cages = [
        for (final cells in groups)
          _createCage(cells, solution, mode, difficulty, random),
      ];
      final puzzle = _makePuzzle(size, solution, cages);
      final unique = _makeUnique(
        puzzle,
        mode: mode,
        difficulty: difficulty,
        random: random,
        maxSingles: maxSingles,
      );
      if (countSolutions(unique, limit: 2) == 1 &&
          _singleCageCount(unique.cages) <= maxSingles) {
        return unique;
      }
    }
    throw StateError('Unable to generate a unique $size × $size puzzle.');
  }

  Future<Puzzle> generateAsync({
    required int size,
    PuzzleDifficulty difficulty = PuzzleDifficulty.medium,
    PuzzleMode mode = PuzzleMode.mixed,
  }) {
    return generatePuzzleAsync(
      size: size,
      seed: seed,
      difficulty: difficulty,
      mode: mode,
    );
  }

  List<List<int>> _latinSquare(int size, Random random) {
    final rowOrder = List<int>.generate(size, (index) => index)
      ..shuffle(random);
    final columnOrder = List<int>.generate(size, (index) => index)
      ..shuffle(random);
    final symbols = List<int>.generate(size, (index) => index + 1)
      ..shuffle(random);
    return List.generate(
      size,
      (row) => List.generate(
        size,
        (column) => symbols[(rowOrder[row] + columnOrder[column]) % size],
      ),
    );
  }

  List<List<CellPosition>> _partition(
    int size,
    PuzzleDifficulty difficulty,
    Random random,
  ) {
    final remaining = <CellPosition>[
      for (var row = 0; row < size; row++)
        for (var column = 0; column < size; column++) CellPosition(row, column),
    ];
    var groups = <List<CellPosition>>[];

    while (remaining.isNotEmpty) {
      final choices = remaining.toList()..sort();
      final start = choices[random.nextInt(choices.length)];
      final desiredSize = _desiredCageSize(size, difficulty, random);
      final group = <CellPosition>[start];
      remaining.remove(start);

      while (group.length < desiredSize) {
        final frontier = <CellPosition>[];
        for (final cell in group) {
          for (final neighbor in _neighbors(cell, size)) {
            if (remaining.contains(neighbor) && !frontier.contains(neighbor)) {
              frontier.add(neighbor);
            }
          }
        }
        if (frontier.isEmpty) {
          break;
        }
        final options = frontier.toList()..sort();
        final next = options[random.nextInt(options.length)];
        group.add(next);
        remaining.remove(next);
      }
      group.sort();
      groups.add(group);
    }
    groups = _mergeExcessSingletons(groups, size, random);
    groups.sort((first, second) => first.first.compareTo(second.first));
    return groups;
  }

  int _desiredCageSize(
    int boardSize,
    PuzzleDifficulty difficulty,
    Random random,
  ) {
    final roll = random.nextInt(100);
    final desired = switch (difficulty) {
      PuzzleDifficulty.easy =>
        roll < 56
            ? 2
            : roll < 92
            ? 3
            : 4,
      PuzzleDifficulty.medium =>
        roll < 42
            ? 2
            : roll < 88
            ? 3
            : 4,
      PuzzleDifficulty.hard =>
        roll < 28
            ? 2
            : roll < 74
            ? 3
            : 4,
    };
    return boardSize == 3 ? min(3, desired) : desired;
  }

  List<List<CellPosition>> _mergeExcessSingletons(
    List<List<CellPosition>> original,
    int size,
    Random random,
  ) {
    final groups = [
      for (final group in original) List<CellPosition>.from(group)..sort(),
    ];
    final maxSingles = _maxSingleCages(size);
    final maxCageSize = size == 3 ? 3 : 4;

    while (_singleGroupCount(groups) > maxSingles) {
      final mergeOptions =
          <({int singleIndex, int neighborIndex, int neighborSize})>[];
      for (var singleIndex = 0; singleIndex < groups.length; singleIndex++) {
        final single = groups[singleIndex];
        if (single.length != 1) {
          continue;
        }
        final cell = single.single;
        for (
          var neighborIndex = 0;
          neighborIndex < groups.length;
          neighborIndex++
        ) {
          if (neighborIndex == singleIndex ||
              groups[neighborIndex].length >= maxCageSize) {
            continue;
          }
          if (groups[neighborIndex].any(
            (candidate) => _areNeighbors(cell, candidate),
          )) {
            mergeOptions.add((
              singleIndex: singleIndex,
              neighborIndex: neighborIndex,
              neighborSize: groups[neighborIndex].length,
            ));
          }
        }
      }
      if (mergeOptions.isEmpty) {
        break;
      }
      mergeOptions.sort((first, second) {
        final sizeComparison = first.neighborSize.compareTo(
          second.neighborSize,
        );
        if (sizeComparison != 0) {
          return sizeComparison;
        }
        return first.singleIndex.compareTo(second.singleIndex);
      });
      final smallestSize = mergeOptions.first.neighborSize;
      final preferred = mergeOptions
          .where((option) => option.neighborSize == smallestSize)
          .toList();
      final selected = preferred[random.nextInt(preferred.length)];
      final singleCell = groups[selected.singleIndex].single;
      groups[selected.neighborIndex]
        ..add(singleCell)
        ..sort();
      groups.removeAt(selected.singleIndex);
    }
    return groups;
  }

  bool _areNeighbors(CellPosition first, CellPosition second) {
    return (first.row - second.row).abs() +
            (first.column - second.column).abs() ==
        1;
  }

  int _maxSingleCages(int size) {
    if (size <= 4) {
      return 2;
    }
    return max(1, size * size ~/ 10);
  }

  int _singleGroupCount(List<List<CellPosition>> groups) {
    return groups.where((group) => group.length == 1).length;
  }

  Cage _createCage(
    List<CellPosition> cells,
    List<List<int>> solution,
    PuzzleMode mode,
    PuzzleDifficulty difficulty,
    Random random,
  ) {
    final orderedCells = List<CellPosition>.from(cells)..sort();
    final values = [
      for (final cell in orderedCells) solution[cell.row][cell.column],
    ];
    if (orderedCells.length == 1) {
      return Cage(
        cells: orderedCells,
        target: values.single,
        operator: CageOperator.single,
      );
    }

    final actualOperator = _chooseOperator(values, mode, difficulty, random);
    return Cage(
      cells: orderedCells,
      target: _targetFor(actualOperator, values),
      operator: mode == PuzzleMode.hidden
          ? CageOperator.hidden
          : actualOperator,
    );
  }

  CageOperator _chooseOperator(
    List<int> values,
    PuzzleMode mode,
    PuzzleDifficulty difficulty,
    Random random,
  ) {
    if (mode == PuzzleMode.addOnly) {
      return CageOperator.add;
    }
    if (mode == PuzzleMode.addSubtract) {
      if (values.length == 2 && random.nextBool()) {
        return CageOperator.subtract;
      }
      return CageOperator.add;
    }

    final options = <CageOperator>[CageOperator.add, CageOperator.multiply];
    if (values.length == 2) {
      options.add(CageOperator.subtract);
      final high = max(values[0], values[1]);
      final low = min(values[0], values[1]);
      if (high % low == 0) {
        options.add(CageOperator.divide);
      }
    }
    if (difficulty == PuzzleDifficulty.easy) {
      options.add(CageOperator.add);
    } else if (difficulty == PuzzleDifficulty.hard) {
      options.add(CageOperator.multiply);
    }
    return options[random.nextInt(options.length)];
  }

  int _targetFor(CageOperator operator, List<int> values) {
    return switch (operator) {
      CageOperator.add => values.fold(0, (sum, value) => sum + value),
      CageOperator.multiply => values.fold(
        1,
        (product, value) => product * value,
      ),
      CageOperator.subtract => (values[0] - values[1]).abs(),
      CageOperator.divide =>
        max(values[0], values[1]) ~/ min(values[0], values[1]),
      CageOperator.single => values.single,
      CageOperator.hidden => throw ArgumentError(
        'A hidden cage needs a concrete operator to calculate its target.',
      ),
    };
  }

  Puzzle _makeUnique(
    Puzzle original, {
    required PuzzleMode mode,
    required PuzzleDifficulty difficulty,
    required Random random,
    required int maxSingles,
  }) {
    var cages = List<Cage>.from(original.cages);
    var puzzle = _makePuzzle(original.size, original.solution, cages);

    while (countSolutions(puzzle, limit: 2) != 1) {
      final split = _splitForUniqueness(
        cages,
        original.solution,
        mode,
        difficulty,
        random,
        maxSingles,
      );
      if (split == null) {
        break;
      }
      cages = split;
      puzzle = _makePuzzle(original.size, original.solution, cages);
    }
    return puzzle;
  }

  int _singleCageCount(List<Cage> cages) {
    return cages.where((cage) => cage.cells.length == 1).length;
  }

  List<Cage>? _splitForUniqueness(
    List<Cage> cages,
    List<List<int>> solution,
    PuzzleMode mode,
    PuzzleDifficulty difficulty,
    Random random,
    int maxSingles,
  ) {
    for (final cage in cages.where((item) => item.cells.length == 4)) {
      final balanced = _connectedTwoByTwoSplit(cage.cells, random);
      if (balanced != null) {
        return _replaceCage(cages, cage, [
          _createCage(balanced.first, solution, mode, difficulty, random),
          _createCage(balanced.last, solution, mode, difficulty, random),
        ]);
      }
    }

    final currentSingles = _singleCageCount(cages);
    final candidates =
        cages.where((cage) {
          if (cage.cells.length == 3) {
            return currentSingles + 1 <= maxSingles;
          }
          if (cage.cells.length == 2) {
            return currentSingles + 2 <= maxSingles;
          }
          return false;
        }).toList()..sort((first, second) {
          final lengthComparison = second.cells.length.compareTo(
            first.cells.length,
          );
          if (lengthComparison != 0) {
            return lengthComparison;
          }
          return first.cells.first.compareTo(second.cells.first);
        });
    if (candidates.isEmpty) {
      return null;
    }

    final cage = candidates.first;
    final leaf = _removableCells(cage.cells).first;
    final remainder = List<CellPosition>.from(cage.cells)..remove(leaf);
    return _replaceCage(cages, cage, [
      _createCage([leaf], solution, mode, difficulty, random),
      _createCage(remainder, solution, mode, difficulty, random),
    ]);
  }

  List<List<CellPosition>>? _connectedTwoByTwoSplit(
    List<CellPosition> cells,
    Random random,
  ) {
    final options = <List<List<CellPosition>>>[];
    for (var first = 0; first < cells.length; first++) {
      for (var second = first + 1; second < cells.length; second++) {
        final left = [cells[first], cells[second]]..sort();
        final right = [
          for (var index = 0; index < cells.length; index++)
            if (index != first && index != second) cells[index],
        ]..sort();
        if (_isConnected(left.toSet()) && _isConnected(right.toSet())) {
          final duplicate = options.any(
            (option) =>
                option.first.toSet().containsAll(left) ||
                option.last.toSet().containsAll(left),
          );
          if (!duplicate) {
            options.add([left, right]);
          }
        }
      }
    }
    return options.isEmpty ? null : options[random.nextInt(options.length)];
  }

  List<Cage> _replaceCage(
    List<Cage> cages,
    Cage replaced,
    List<Cage> replacement,
  ) {
    return [
      for (final existing in cages)
        if (!identical(existing, replaced)) existing else ...replacement,
    ]..sort((first, second) => first.cells.first.compareTo(second.cells.first));
  }

  List<CellPosition> _removableCells(List<CellPosition> cells) {
    final removable = <CellPosition>[];
    for (final candidate in cells) {
      final remainder = cells.where((cell) => cell != candidate).toSet();
      if (remainder.length <= 1 || _isConnected(remainder)) {
        removable.add(candidate);
      }
    }
    removable.sort();
    return removable;
  }

  bool _isConnected(Set<CellPosition> cells) {
    if (cells.isEmpty) {
      return true;
    }
    final reached = <CellPosition>{cells.first};
    final pending = <CellPosition>[cells.first];
    while (pending.isNotEmpty) {
      final cell = pending.removeLast();
      for (final neighbor in _neighbors(cell, 9)) {
        if (cells.contains(neighbor) && reached.add(neighbor)) {
          pending.add(neighbor);
        }
      }
    }
    return reached.length == cells.length;
  }

  Iterable<CellPosition> _neighbors(CellPosition cell, int size) sync* {
    if (cell.row > 0) {
      yield CellPosition(cell.row - 1, cell.column);
    }
    if (cell.row + 1 < size) {
      yield CellPosition(cell.row + 1, cell.column);
    }
    if (cell.column > 0) {
      yield CellPosition(cell.row, cell.column - 1);
    }
    if (cell.column + 1 < size) {
      yield CellPosition(cell.row, cell.column + 1);
    }
  }

  Puzzle _makePuzzle(int size, List<List<int>> solution, List<Cage> cages) {
    return Puzzle(size: size, cages: cages, solution: solution);
  }
}
