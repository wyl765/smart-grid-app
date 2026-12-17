import 'models.dart';

bool cageValuesSatisfy(CageOperator operator, int target, List<int> values) {
  if (values.isEmpty) {
    return false;
  }
  switch (operator) {
    case CageOperator.single:
      return values.length == 1 && values.single == target;
    case CageOperator.add:
      return values.fold<int>(0, (sum, value) => sum + value) == target;
    case CageOperator.multiply:
      return values.fold<int>(1, (product, value) => product * value) == target;
    case CageOperator.subtract:
      return _subtractionMatches(values, target);
    case CageOperator.divide:
      return _divisionMatches(values, target);
    case CageOperator.hidden:
      if (values.length == 1) {
        return values.single == target;
      }
      return cageValuesSatisfy(CageOperator.add, target, values) ||
          cageValuesSatisfy(CageOperator.subtract, target, values) ||
          cageValuesSatisfy(CageOperator.multiply, target, values) ||
          cageValuesSatisfy(CageOperator.divide, target, values);
  }
}

List<List<int>> legalCageTuples(int size, Cage cage) {
  final tuples = <List<int>>[];
  final values = List<int>.filled(cage.cells.length, 0);

  void build(int index) {
    if (index == values.length) {
      if (cageValuesSatisfy(cage.operator, cage.target, values)) {
        tuples.add(List<int>.from(values));
      }
      return;
    }

    for (var value = 1; value <= size; value++) {
      var conflicts = false;
      for (var previous = 0; previous < index; previous++) {
        final sameRow = cage.cells[previous].row == cage.cells[index].row;
        final sameColumn =
            cage.cells[previous].column == cage.cells[index].column;
        if ((sameRow || sameColumn) && values[previous] == value) {
          conflicts = true;
          break;
        }
      }
      if (!conflicts) {
        values[index] = value;
        build(index + 1);
      }
    }
  }

  build(0);
  return tuples;
}

List<List<int>>? solve(Puzzle puzzle) => const PuzzleSolver().solve(puzzle);

int countSolutions(Puzzle puzzle, {int limit = 2}) {
  return const PuzzleSolver().countSolutions(puzzle, limit: limit);
}

class PuzzleSolver {
  const PuzzleSolver();

  List<List<int>>? solve(Puzzle puzzle) {
    final search = _Search(puzzle);
    return search.firstSolution();
  }

  int countSolutions(Puzzle puzzle, {int limit = 2}) {
    if (limit < 1) {
      throw RangeError.range(limit, 1, null, 'limit');
    }
    final search = _Search(puzzle);
    return search.count(limit);
  }
}

class _Search {
  _Search(this.puzzle)
    : size = puzzle.size,
      fullMask = (1 << puzzle.size) - 1,
      cageTuples = [
        for (final cage in puzzle.cages) legalCageTuples(puzzle.size, cage),
      ],
      cageIndexes = List.generate(
        puzzle.size,
        (_) => List<int>.filled(puzzle.size, -1),
      ) {
    for (var index = 0; index < puzzle.cages.length; index++) {
      for (final cell in puzzle.cages[index].cells) {
        cageIndexes[cell.row][cell.column] = index;
      }
    }
  }

  final Puzzle puzzle;
  final int size;
  final int fullMask;
  final List<List<List<int>>> cageTuples;
  final List<List<int>> cageIndexes;

  List<List<int>>? firstSolution() {
    final domains = _initialDomains();
    if (domains == null) {
      return null;
    }
    return _findFirst(domains);
  }

  int count(int limit) {
    final domains = _initialDomains();
    if (domains == null) {
      return 0;
    }
    return _count(domains, limit);
  }

  List<List<int>>? _initialDomains() {
    final domains = List.generate(
      size,
      (_) => List<int>.filled(size, fullMask),
    );
    for (var row = 0; row < size; row++) {
      for (var column = 0; column < size; column++) {
        final value = puzzle.playerState[row][column];
        if (value != null) {
          domains[row][column] = _bit(value);
        }
      }
    }
    return _propagate(domains) ? domains : null;
  }

  List<List<int>>? _findFirst(List<List<int>> domains) {
    if (!_propagate(domains)) {
      return null;
    }
    final choice = _minimumRemainingCell(domains);
    if (choice == null) {
      return _toGrid(domains);
    }
    final mask = domains[choice.row][choice.column];
    for (var value = 1; value <= size; value++) {
      final bit = _bit(value);
      if (mask & bit == 0) {
        continue;
      }
      final branch = _copyDomains(domains);
      branch[choice.row][choice.column] = bit;
      final answer = _findFirst(branch);
      if (answer != null) {
        return answer;
      }
    }
    return null;
  }

  int _count(List<List<int>> domains, int limit) {
    if (!_propagate(domains)) {
      return 0;
    }
    final choice = _minimumRemainingCell(domains);
    if (choice == null) {
      return 1;
    }
    var count = 0;
    final mask = domains[choice.row][choice.column];
    for (var value = 1; value <= size; value++) {
      final bit = _bit(value);
      if (mask & bit == 0) {
        continue;
      }
      final branch = _copyDomains(domains);
      branch[choice.row][choice.column] = bit;
      count += _count(branch, limit - count);
      if (count >= limit) {
        return count;
      }
    }
    return count;
  }

  bool _propagate(List<List<int>> domains) {
    var changed = true;
    while (changed) {
      changed = false;

      for (var row = 0; row < size; row++) {
        final result = _propagateLine(
          List.generate(size, (column) => domains[row][column]),
          (index, mask) => domains[row][index] = mask,
        );
        if (!result.valid) {
          return false;
        }
        changed = changed || result.changed;
      }
      for (var column = 0; column < size; column++) {
        final result = _propagateLine(
          List.generate(size, (row) => domains[row][column]),
          (index, mask) => domains[index][column] = mask,
        );
        if (!result.valid) {
          return false;
        }
        changed = changed || result.changed;
      }

      for (var cageIndex = 0; cageIndex < puzzle.cages.length; cageIndex++) {
        final cage = puzzle.cages[cageIndex];
        final viable = cageTuples[cageIndex].where((tuple) {
          for (var index = 0; index < cage.cells.length; index++) {
            final cell = cage.cells[index];
            if (domains[cell.row][cell.column] & _bit(tuple[index]) == 0) {
              return false;
            }
          }
          return true;
        }).toList();
        if (viable.isEmpty) {
          return false;
        }
        for (var index = 0; index < cage.cells.length; index++) {
          var supported = 0;
          for (final tuple in viable) {
            supported |= _bit(tuple[index]);
          }
          final cell = cage.cells[index];
          final reduced = domains[cell.row][cell.column] & supported;
          if (reduced == 0) {
            return false;
          }
          if (reduced != domains[cell.row][cell.column]) {
            domains[cell.row][cell.column] = reduced;
            changed = true;
          }
        }
      }
    }
    return true;
  }

  _PropagationResult _propagateLine(
    List<int> line,
    void Function(int index, int mask) update,
  ) {
    var assigned = 0;
    for (final mask in line) {
      if (_isSingle(mask)) {
        if (assigned & mask != 0) {
          return const _PropagationResult(valid: false, changed: false);
        }
        assigned |= mask;
      }
    }

    var changed = false;
    for (var index = 0; index < size; index++) {
      if (_isSingle(line[index])) {
        continue;
      }
      final reduced = line[index] & ~assigned;
      if (reduced == 0) {
        return const _PropagationResult(valid: false, changed: false);
      }
      if (reduced != line[index]) {
        line[index] = reduced;
        update(index, reduced);
        changed = true;
      }
    }

    for (var value = 1; value <= size; value++) {
      final bit = _bit(value);
      var onlyIndex = -1;
      var occurrences = 0;
      for (var index = 0; index < size; index++) {
        if (line[index] & bit != 0) {
          occurrences++;
          onlyIndex = index;
        }
      }
      if (occurrences == 0) {
        return const _PropagationResult(valid: false, changed: false);
      }
      if (occurrences == 1 && line[onlyIndex] != bit) {
        line[onlyIndex] = bit;
        update(onlyIndex, bit);
        changed = true;
      }
    }
    return _PropagationResult(valid: true, changed: changed);
  }

  CellPosition? _minimumRemainingCell(List<List<int>> domains) {
    CellPosition? best;
    var bestSize = size + 1;
    for (var row = 0; row < size; row++) {
      for (var column = 0; column < size; column++) {
        final count = _bitCount(domains[row][column]);
        if (count > 1 && count < bestSize) {
          best = CellPosition(row, column);
          bestSize = count;
        }
      }
    }
    return best;
  }

  List<List<int>> _toGrid(List<List<int>> domains) {
    return List.generate(
      size,
      (row) =>
          List.generate(size, (column) => _singleValue(domains[row][column])),
    );
  }

  List<List<int>> _copyDomains(List<List<int>> domains) {
    return domains.map((row) => List<int>.from(row)).toList();
  }

  int _bit(int value) => 1 << (value - 1);

  bool _isSingle(int mask) => mask != 0 && mask & (mask - 1) == 0;

  int _singleValue(int mask) => mask.bitLength;

  int _bitCount(int mask) {
    var count = 0;
    while (mask != 0) {
      mask &= mask - 1;
      count++;
    }
    return count;
  }
}

class _PropagationResult {
  const _PropagationResult({required this.valid, required this.changed});

  final bool valid;
  final bool changed;
}

bool _subtractionMatches(List<int> values, int target) {
  if (values.length == 1) {
    return values.single == target;
  }
  final largest = values.reduce(
    (first, second) => first > second ? first : second,
  );
  final remainder = values.fold<int>(0, (sum, value) => sum + value) - largest;
  return largest - remainder == target;
}

bool _divisionMatches(List<int> values, int target) {
  if (values.length == 1) {
    return values.single == target;
  }
  final largest = values.reduce(
    (first, second) => first > second ? first : second,
  );
  var divisor = 1;
  var skippedLargest = false;
  for (final value in values) {
    if (!skippedLargest && value == largest) {
      skippedLargest = true;
    } else {
      divisor *= value;
    }
  }
  return divisor != 0 && largest % divisor == 0 && largest ~/ divisor == target;
}
