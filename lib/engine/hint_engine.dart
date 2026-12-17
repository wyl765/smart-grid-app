import 'models.dart';
import 'solver.dart';

enum HintRule {
  singleCell,
  rowOrColumnMissingOne,
  cageFinalCell,
  latinSumDifference,
  cageCandidateIntersection,
  fallback,
}

class PuzzleHint {
  PuzzleHint({
    required this.rule,
    required List<CellPosition> highlightedCells,
    required this.explanation,
    this.value,
    Set<int>? candidates,
  }) : highlightedCells = List.unmodifiable(highlightedCells),
       candidates = Set.unmodifiable(candidates ?? const <int>{});

  final HintRule rule;
  final List<CellPosition> highlightedCells;
  final String explanation;
  final int? value;
  final Set<int> candidates;
}

class HintEngine {
  const HintEngine();

  List<List<int>> legalCombinations(Puzzle puzzle, Cage cage) {
    final board = puzzle.playerState;
    return legalCageTuples(puzzle.size, cage).where((tuple) {
      for (var index = 0; index < cage.cells.length; index++) {
        final cell = cage.cells[index];
        final current = board[cell.row][cell.column];
        if (current != null && current != tuple[index]) {
          return false;
        }
        for (var column = 0; column < puzzle.size; column++) {
          final other = CellPosition(cell.row, column);
          if (!cage.contains(other) &&
              board[cell.row][column] == tuple[index]) {
            return false;
          }
        }
        for (var row = 0; row < puzzle.size; row++) {
          final other = CellPosition(row, cell.column);
          if (!cage.contains(other) &&
              board[row][cell.column] == tuple[index]) {
            return false;
          }
        }
      }
      return true;
    }).toList();
  }

  PuzzleHint? nextHint(Puzzle puzzle) {
    if (puzzle.isComplete) {
      return null;
    }
    return _singleCellHint(puzzle) ??
        _missingOneHint(puzzle) ??
        _cageFinalCellHint(puzzle) ??
        _latinSumHint(puzzle) ??
        _cageIntersectionHint(puzzle) ??
        _fallbackHint(puzzle);
  }

  PuzzleHint? getHint(Puzzle puzzle) => nextHint(puzzle);

  PuzzleHint? _singleCellHint(Puzzle puzzle) {
    for (final cage in puzzle.cages) {
      if (cage.cells.length != 1) {
        continue;
      }
      final cell = cage.cells.single;
      if (puzzle.playerState[cell.row][cell.column] == null &&
          _isLatinLegal(puzzle, cell, cage.target)) {
        return PuzzleHint(
          rule: HintRule.singleCell,
          highlightedCells: [cell],
          value: cage.target,
          candidates: {cage.target},
          explanation: '这是单格笼，目标数就是答案：在该格填入 ${cage.target}。',
        );
      }
    }
    return null;
  }

  PuzzleHint? _missingOneHint(Puzzle puzzle) {
    for (var row = 0; row < puzzle.size; row++) {
      final empty = <CellPosition>[];
      final present = <int>{};
      for (var column = 0; column < puzzle.size; column++) {
        final value = puzzle.playerState[row][column];
        if (value == null) {
          empty.add(CellPosition(row, column));
        } else {
          present.add(value);
        }
      }
      if (empty.length == 1) {
        final missing = _numbers(puzzle.size).difference(present);
        if (missing.length == 1 &&
            _isCageCandidate(puzzle, empty.single, missing.single)) {
          return PuzzleHint(
            rule: HintRule.rowOrColumnMissingOne,
            highlightedCells: empty,
            value: missing.single,
            candidates: missing,
            explanation:
                '第 ${row + 1} 行只缺一个数 ${missing.single}，该格应填 ${missing.single}。',
          );
        }
      }
    }

    for (var column = 0; column < puzzle.size; column++) {
      final empty = <CellPosition>[];
      final present = <int>{};
      for (var row = 0; row < puzzle.size; row++) {
        final value = puzzle.playerState[row][column];
        if (value == null) {
          empty.add(CellPosition(row, column));
        } else {
          present.add(value);
        }
      }
      if (empty.length == 1) {
        final missing = _numbers(puzzle.size).difference(present);
        if (missing.length == 1 &&
            _isCageCandidate(puzzle, empty.single, missing.single)) {
          return PuzzleHint(
            rule: HintRule.rowOrColumnMissingOne,
            highlightedCells: empty,
            value: missing.single,
            candidates: missing,
            explanation:
                '第 ${column + 1} 列只缺一个数 ${missing.single}，该格应填 ${missing.single}。',
          );
        }
      }
    }
    return null;
  }

  PuzzleHint? _cageFinalCellHint(Puzzle puzzle) {
    for (final cage in puzzle.cages) {
      final empty = cage.cells
          .where((cell) => puzzle.playerState[cell.row][cell.column] == null)
          .toList();
      if (empty.length != 1) {
        continue;
      }
      final combinations = legalCombinations(puzzle, cage);
      final index = cage.cells.indexOf(empty.single);
      final possible = {for (final values in combinations) values[index]};
      if (possible.length == 1) {
        return PuzzleHint(
          rule: HintRule.cageFinalCell,
          highlightedCells: empty,
          value: possible.single,
          candidates: possible,
          explanation:
              '这个笼只剩最后一格；根据目标 ${cage.target} 反推，该格只能是 ${possible.single}。',
        );
      }
    }
    return null;
  }

  PuzzleHint? _latinSumHint(Puzzle puzzle) {
    final total = puzzle.size * (puzzle.size + 1) ~/ 2;
    for (var row = 0; row < puzzle.size; row++) {
      final empty = <CellPosition>[];
      var knownSum = 0;
      for (var column = 0; column < puzzle.size; column++) {
        final value = puzzle.playerState[row][column];
        if (value == null) {
          empty.add(CellPosition(row, column));
        } else {
          knownSum += value;
        }
      }
      if (empty.length >= 2 && knownSum > 0) {
        final remainder = total - knownSum;
        return PuzzleHint(
          rule: HintRule.latinSumDifference,
          highlightedCells: empty,
          candidates: _lineCandidates(puzzle, empty.first),
          explanation:
              '每行 1 到 ${puzzle.size} 的总和是 $total；第 ${row + 1} 行已知数之和为 $knownSum，所以标记格合计为 $remainder。',
        );
      }
    }

    for (var column = 0; column < puzzle.size; column++) {
      final empty = <CellPosition>[];
      var knownSum = 0;
      for (var row = 0; row < puzzle.size; row++) {
        final value = puzzle.playerState[row][column];
        if (value == null) {
          empty.add(CellPosition(row, column));
        } else {
          knownSum += value;
        }
      }
      if (empty.length >= 2 && knownSum > 0) {
        final remainder = total - knownSum;
        return PuzzleHint(
          rule: HintRule.latinSumDifference,
          highlightedCells: empty,
          candidates: _lineCandidates(puzzle, empty.first),
          explanation:
              '每列 1 到 ${puzzle.size} 的总和是 $total；第 ${column + 1} 列已知数之和为 $knownSum，所以标记格合计为 $remainder。',
        );
      }
    }
    return null;
  }

  PuzzleHint? _cageIntersectionHint(Puzzle puzzle) {
    for (final cage in puzzle.cages) {
      final combinations = legalCombinations(puzzle, cage);
      if (combinations.isEmpty) {
        continue;
      }
      for (var index = 0; index < cage.cells.length; index++) {
        final cell = cage.cells[index];
        if (puzzle.playerState[cell.row][cell.column] != null) {
          continue;
        }
        final possible = {for (final values in combinations) values[index]};
        final linePossible = _lineCandidates(puzzle, cell);
        final intersection = possible.intersection(linePossible);
        if (intersection.isEmpty || intersection.length == puzzle.size) {
          continue;
        }
        final exact = intersection.length == 1 ? intersection.single : null;
        return PuzzleHint(
          rule: HintRule.cageCandidateIntersection,
          highlightedCells: [cell],
          value: exact,
          candidates: intersection,
          explanation: exact == null
              ? '结合笼目标与同行同列限制，这一格只可能是 ${_formatValues(intersection)}。'
              : '笼的可行组合与同行同列候选取交集后只剩 $exact，因此该格填 $exact。',
        );
      }
    }
    return null;
  }

  PuzzleHint? _fallbackHint(Puzzle puzzle) {
    for (var row = 0; row < puzzle.size; row++) {
      for (var column = 0; column < puzzle.size; column++) {
        if (puzzle.playerState[row][column] != null) {
          continue;
        }
        final cell = CellPosition(row, column);
        final cage = puzzle.cageAt(cell);
        final combinations = legalCombinations(puzzle, cage);
        final index = cage.cells.indexOf(cell);
        final cageValues = {for (final values in combinations) values[index]};
        final candidates = cageValues.intersection(
          _lineCandidates(puzzle, cell),
        );
        return PuzzleHint(
          rule: HintRule.fallback,
          highlightedCells: [cell],
          value: candidates.length == 1 ? candidates.single : null,
          candidates: candidates,
          explanation: candidates.isEmpty
              ? '当前填写产生了冲突，请检查这个格所在的行、列和笼。'
              : '先检查这个格：结合行、列和笼约束，候选为 ${_formatValues(candidates)}。',
        );
      }
    }
    return null;
  }

  bool _isCageCandidate(Puzzle puzzle, CellPosition cell, int value) {
    final cage = puzzle.cageAt(cell);
    final index = cage.cells.indexOf(cell);
    return legalCombinations(
      puzzle,
      cage,
    ).any((combination) => combination[index] == value);
  }

  bool _isLatinLegal(Puzzle puzzle, CellPosition cell, int value) {
    return !puzzle.playerState[cell.row].contains(value) &&
        !List.generate(
          puzzle.size,
          (row) => puzzle.playerState[row][cell.column],
        ).contains(value);
  }

  Set<int> _lineCandidates(Puzzle puzzle, CellPosition cell) {
    final unavailable = <int>{
      ...puzzle.playerState[cell.row].whereType<int>(),
      for (var row = 0; row < puzzle.size; row++)
        if (puzzle.playerState[row][cell.column] case final int value) value,
    };
    return _numbers(puzzle.size).difference(unavailable);
  }

  Set<int> _numbers(int size) => {
    for (var value = 1; value <= size; value++) value,
  };

  String _formatValues(Set<int> values) {
    final sorted = values.toList()..sort();
    return sorted.join('、');
  }
}
