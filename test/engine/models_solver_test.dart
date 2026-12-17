import 'package:flutter_test/flutter_test.dart';
import 'package:smart_grid_quest/engine/models.dart';
import 'package:smart_grid_quest/engine/solver.dart';

void main() {
  group('models', () {
    test('player state, notes, undo, and JSON round-trip', () {
      final puzzle = _singleCellPuzzle();
      const cell = CellCoord(0, 0);

      puzzle.toggleNote(cell, 2);
      puzzle.setValue(cell, 1);
      expect(puzzle.playerState[0][0], 1);
      expect(puzzle.notes[0][0], isEmpty);
      expect(puzzle.undo(), isTrue);
      expect(puzzle.playerState[0][0], isNull);
      expect(puzzle.notes[0][0], {2});

      final restored = Puzzle.fromJson(puzzle.toJson());
      expect(restored.size, puzzle.size);
      expect(restored.solution, puzzle.solution);
      expect(restored.notes[0][0], {2});
      expect(restored.undoStack, hasLength(1));
    });
  });

  group('cage arithmetic', () {
    test('supports every visible and hidden relation exactly', () {
      expect(cageValuesSatisfy(CageOperator.add, 6, [1, 2, 3]), isTrue);
      expect(cageValuesSatisfy(CageOperator.multiply, 12, [2, 2, 3]), isTrue);
      expect(cageValuesSatisfy(CageOperator.subtract, 2, [4, 2]), isTrue);
      expect(cageValuesSatisfy(CageOperator.divide, 3, [6, 2]), isTrue);
      expect(cageValuesSatisfy(CageOperator.single, 3, [3]), isTrue);
      expect(cageValuesSatisfy(CageOperator.hidden, 2, [1, 3]), isTrue);
      expect(cageValuesSatisfy(CageOperator.hidden, 3, [3]), isTrue);
      expect(cageValuesSatisfy(CageOperator.divide, 2, [5, 2]), isFalse);
    });
  });

  group('solver', () {
    test('solves exact Latin and cage constraints and counts uniquely', () {
      final puzzle = _singleCellPuzzle();
      expect(countSolutions(puzzle), 1);
      expect(solve(puzzle), puzzle.solution);
    });

    test('honors current player state', () {
      final puzzle = _singleCellPuzzle();
      puzzle.setValue(const CellPosition(0, 0), 2);
      expect(solve(puzzle), isNull);
      expect(countSolutions(puzzle), 0);
    });
  });
}

Puzzle _singleCellPuzzle() {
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
