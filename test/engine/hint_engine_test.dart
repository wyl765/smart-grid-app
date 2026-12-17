import 'package:flutter_test/flutter_test.dart';
import 'package:smart_grid_quest/engine/hint_engine.dart';
import 'package:smart_grid_quest/engine/models.dart';

void main() {
  const engine = HintEngine();

  test('legal combinations honor cage, row, and column constraints', () {
    final puzzle = _multiCagePuzzle();
    puzzle.setValue(const CellPosition(0, 2), 3);
    final combinations = engine.legalCombinations(
      puzzle,
      puzzle.cageAt(const CellPosition(0, 0)),
    );

    expect(
      combinations,
      containsAll(<List<int>>[
        [1, 2],
        [2, 1],
      ]),
    );
    expect(combinations, hasLength(2));
  });

  test('hidden combinations accept any standard arithmetic relation', () {
    final puzzle = _hiddenPuzzle();
    final combinations = engine.legalCombinations(puzzle, puzzle.cages.first);

    expect(combinations, contains(equals([1, 3])));
    expect(combinations, contains(equals([3, 1])));
    expect(combinations, contains(equals([1, 2])));
    expect(combinations, contains(equals([2, 1])));
  });

  test('returns ordered Chinese single-cell and missing-one hints', () {
    final singlePuzzle = _singleCagePuzzle();
    final singleHint = engine.nextHint(singlePuzzle)!;
    expect(singleHint.rule, HintRule.singleCell);
    expect(singleHint.value, 1);
    expect(singleHint.explanation, contains('单格笼'));

    final missingPuzzle = _multiCagePuzzle();
    missingPuzzle
      ..setValue(const CellPosition(0, 0), 1)
      ..setValue(const CellPosition(0, 1), 2);
    final missingHint = engine.nextHint(missingPuzzle)!;
    expect(missingHint.rule, HintRule.rowOrColumnMissingOne);
    expect(missingHint.value, 3);
    expect(missingHint.explanation, contains('只缺一个数'));
  });

  test('uses cage final deduction before Latin sum difference', () {
    final puzzle = _multiCagePuzzle();
    puzzle.setValue(const CellPosition(0, 0), 1);

    final hint = engine.nextHint(puzzle)!;
    expect(hint.rule, HintRule.cageFinalCell);
    expect(hint.value, 2);
    expect(hint.highlightedCells, [const CellPosition(0, 1)]);
    expect(hint.explanation, contains('最后一格'));
  });

  test('provides a Latin total step without revealing the solution', () {
    final puzzle = _multiCagePuzzle();
    puzzle.setValue(const CellPosition(2, 0), 3);

    final hint = engine.nextHint(puzzle)!;
    expect(hint.rule, HintRule.latinSumDifference);
    expect(hint.value, isNull);
    expect(hint.explanation, contains('总和是 6'));
    expect(hint.explanation, isNot(contains(puzzle.solution.toString())));
  });

  test('uses cage candidate intersection on an empty board', () {
    final hint = engine.nextHint(_multiCagePuzzle())!;
    expect(hint.rule, HintRule.cageCandidateIntersection);
    expect(hint.candidates, isNotEmpty);
    expect(hint.explanation, anyOf(contains('候选'), contains('只可能')));
  });
}

Puzzle _multiCagePuzzle() {
  return Puzzle(
    size: 3,
    solution: const [
      [1, 2, 3],
      [2, 3, 1],
      [3, 1, 2],
    ],
    cages: [
      Cage(
        cells: const [CellPosition(0, 0), CellPosition(0, 1)],
        target: 3,
        operator: CageOperator.add,
      ),
      Cage(
        cells: const [CellPosition(0, 2), CellPosition(1, 2)],
        target: 4,
        operator: CageOperator.add,
      ),
      Cage(
        cells: const [CellPosition(1, 0), CellPosition(1, 1)],
        target: 5,
        operator: CageOperator.add,
      ),
      Cage(
        cells: const [
          CellPosition(2, 0),
          CellPosition(2, 1),
          CellPosition(2, 2),
        ],
        target: 6,
        operator: CageOperator.add,
      ),
    ],
  );
}

Puzzle _hiddenPuzzle() {
  return Puzzle(
    size: 3,
    solution: const [
      [1, 2, 3],
      [2, 3, 1],
      [3, 1, 2],
    ],
    cages: [
      Cage(
        cells: const [CellPosition(0, 0), CellPosition(0, 1)],
        target: 2,
        operator: CageOperator.hidden,
      ),
      Cage(
        cells: const [CellPosition(0, 2), CellPosition(1, 2)],
        target: 4,
        operator: CageOperator.add,
      ),
      Cage(
        cells: const [CellPosition(1, 0), CellPosition(1, 1)],
        target: 5,
        operator: CageOperator.add,
      ),
      Cage(
        cells: const [
          CellPosition(2, 0),
          CellPosition(2, 1),
          CellPosition(2, 2),
        ],
        target: 6,
        operator: CageOperator.add,
      ),
    ],
  );
}

Puzzle _singleCagePuzzle() {
  const solution = [
    [1, 2, 3],
    [2, 3, 1],
    [3, 1, 2],
  ];
  return Puzzle(
    size: 3,
    solution: solution,
    cages: [
      for (var row = 0; row < 3; row++)
        for (var column = 0; column < 3; column++)
          Cage(
            cells: [CellPosition(row, column)],
            target: solution[row][column],
            operator: CageOperator.single,
          ),
    ],
  );
}
