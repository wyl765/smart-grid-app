import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

@immutable
class GridCell {
  const GridCell(this.row, this.column);

  final int row;
  final int column;

  @override
  bool operator ==(Object other) =>
      other is GridCell && row == other.row && column == other.column;

  @override
  int get hashCode => Object.hash(row, column);
}

@immutable
class BoardCageView {
  const BoardCageView({
    required this.cells,
    required this.label,
    required this.colorIndex,
  });

  final List<GridCell> cells;
  final String label;
  final int colorIndex;
}

class PuzzleBoard extends StatelessWidget {
  const PuzzleBoard({
    super.key,
    required this.size,
    required this.cages,
    required this.values,
    required this.notes,
    required this.selected,
    required this.conflicts,
    required this.hintCells,
    required this.glowingCages,
    required this.onSelect,
  });

  final int size;
  final List<BoardCageView> cages;
  final List<List<int>> values;
  final Map<GridCell, Set<int>> notes;
  final GridCell selected;
  final Set<GridCell> conflicts;
  final Set<GridCell> hintCells;
  final Set<int> glowingCages;
  final ValueChanged<GridCell> onSelect;

  @override
  Widget build(BuildContext context) {
    final selectedCage = cages.firstWhere(
      (cage) => cage.cells.contains(selected),
      orElse: () => const BoardCageView(cells: [], label: '', colorIndex: 0),
    );
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boardSize = constraints.biggest.shortestSide;
          final cellSize = boardSize / size;
          return SizedBox.square(
            dimension: boardSize,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BoardPainter(
                      size: size,
                      cages: cages,
                      selected: selected,
                      selectedCage: selectedCage.cells.toSet(),
                      conflicts: conflicts,
                      hintCells: hintCells,
                      glowingCages: glowingCages,
                    ),
                  ),
                ),
                for (var row = 0; row < size; row++)
                  for (var column = 0; column < size; column++)
                    Positioned(
                      left: column * cellSize,
                      top: row * cellSize,
                      width: cellSize,
                      height: cellSize,
                      child: Semantics(
                        button: true,
                        label: '第 ${row + 1} 行，第 ${column + 1} 列',
                        child: InkWell(
                          key: ValueKey('cell-$row-$column'),
                          onTap: () => onSelect(GridCell(row, column)),
                          splashColor: AdventureColors.sunshine.withValues(
                            alpha: 0.22,
                          ),
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(
                              'cell-content-$row-$column-'
                              '${values[row][column]}-'
                              '${(notes[GridCell(row, column)] ?? const <int>{}).join()}',
                            ),
                            tween: Tween(begin: 0.72, end: 1),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.elasticOut,
                            builder: (context, scale, child) =>
                                Transform.scale(scale: scale, child: child),
                            child: _CellContent(
                              size: size,
                              value: values[row][column],
                              notes: notes[GridCell(row, column)] ?? const {},
                              selected: selected == GridCell(row, column),
                              conflicted: conflicts.contains(
                                GridCell(row, column),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CellContent extends StatelessWidget {
  const _CellContent({
    required this.size,
    required this.value,
    required this.notes,
    required this.selected,
    required this.conflicted,
  });

  final int size;
  final int value;
  final Set<int> notes;
  final bool selected;
  final bool conflicted;

  @override
  Widget build(BuildContext context) {
    if (value > 0) {
      return Center(
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 150),
          style: TextStyle(
            color: conflicted ? const Color(0xFFCE4438) : AdventureColors.ink,
            fontSize: size <= 4
                ? 29
                : size <= 6
                ? 23
                : 18,
            fontWeight: FontWeight.w900,
          ),
          child: Text('$value'),
        ),
      );
    }
    if (notes.isEmpty) return const SizedBox.expand();
    return Padding(
      padding: EdgeInsets.all(size <= 4 ? 9 : 5),
      child: GridView.count(
        crossAxisCount: 3,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          for (var number = 1; number <= 9; number++)
            Center(
              child: Text(
                number <= size && notes.contains(number) ? '$number' : '',
                style: TextStyle(
                  color: AdventureColors.ink.withValues(alpha: 0.64),
                  fontSize: size <= 5 ? 9 : 7,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter({
    required this.size,
    required this.cages,
    required this.selected,
    required this.selectedCage,
    required this.conflicts,
    required this.hintCells,
    required this.glowingCages,
  });

  final int size;
  final List<BoardCageView> cages;
  final GridCell selected;
  final Set<GridCell> selectedCage;
  final Set<GridCell> conflicts;
  final Set<GridCell> hintCells;
  final Set<int> glowingCages;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final cell = canvasSize.width / size;
    final fill = Paint()..style = PaintingStyle.fill;
    for (final cage in cages) {
      fill.color = AdventureColors
          .cageFills[cage.colorIndex % AdventureColors.cageFills.length]
          .withValues(alpha: 0.7);
      for (final position in cage.cells) {
        canvas.drawRect(
          Rect.fromLTWH(
            position.column * cell,
            position.row * cell,
            cell,
            cell,
          ),
          fill,
        );
      }
    }

    fill.color = AdventureColors.teal.withValues(alpha: 0.12);
    for (var index = 0; index < size; index++) {
      canvas.drawRect(
        Rect.fromLTWH(index * cell, selected.row * cell, cell, cell),
        fill,
      );
      canvas.drawRect(
        Rect.fromLTWH(selected.column * cell, index * cell, cell, cell),
        fill,
      );
    }
    fill.color = AdventureColors.sunshine.withValues(alpha: 0.24);
    for (final position in selectedCage) {
      canvas.drawRect(
        Rect.fromLTWH(position.column * cell, position.row * cell, cell, cell),
        fill,
      );
    }
    fill.color = AdventureColors.coral.withValues(alpha: 0.2);
    canvas.drawRect(
      Rect.fromLTWH(selected.column * cell, selected.row * cell, cell, cell),
      fill,
    );
    fill.color = const Color(0xFFD94C43).withValues(alpha: 0.18);
    for (final position in conflicts) {
      canvas.drawRect(
        Rect.fromLTWH(position.column * cell, position.row * cell, cell, cell),
        fill,
      );
    }
    fill.color = AdventureColors.sky.withValues(alpha: 0.3);
    for (final position in hintCells) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            position.column * cell + 4,
            position.row * cell + 4,
            cell - 8,
            cell - 8,
          ),
          const Radius.circular(9),
        ),
        fill,
      );
    }
    for (final cageIndex in glowingCages) {
      if (cageIndex < 0 || cageIndex >= cages.length) continue;
      final glowPaint = Paint()
        ..color = AdventureColors.sunshine.withValues(alpha: 0.56)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      for (final position in cages[cageIndex].cells) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              position.column * cell + 4,
              position.row * cell + 4,
              cell - 8,
              cell - 8,
            ),
            const Radius.circular(10),
          ),
          glowPaint,
        );
      }
    }

    final thinLine = Paint()
      ..color = AdventureColors.line.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (var index = 1; index < size; index++) {
      canvas.drawLine(
        Offset(index * cell, 0),
        Offset(index * cell, canvasSize.height),
        thinLine,
      );
      canvas.drawLine(
        Offset(0, index * cell),
        Offset(canvasSize.width, index * cell),
        thinLine,
      );
    }

    final cageLine = Paint()
      ..color = AdventureColors.line
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size >= 7 ? 2 : 2.7;
    for (final cage in cages) {
      final members = cage.cells.toSet();
      for (final position in cage.cells) {
        final left = position.column * cell;
        final top = position.row * cell;
        final right = left + cell;
        final bottom = top + cell;
        if (!members.contains(GridCell(position.row - 1, position.column))) {
          canvas.drawLine(Offset(left, top), Offset(right, top), cageLine);
        }
        if (!members.contains(GridCell(position.row + 1, position.column))) {
          canvas.drawLine(
            Offset(left, bottom),
            Offset(right, bottom),
            cageLine,
          );
        }
        if (!members.contains(GridCell(position.row, position.column - 1))) {
          canvas.drawLine(Offset(left, top), Offset(left, bottom), cageLine);
        }
        if (!members.contains(GridCell(position.row, position.column + 1))) {
          canvas.drawLine(Offset(right, top), Offset(right, bottom), cageLine);
        }
      }
      final anchor = cage.cells.reduce(
        (a, b) =>
            a.row < b.row || a.row == b.row && a.column < b.column ? a : b,
      );
      final labelLeft = cell >= 58
          ? 7.0
          : cell >= 42
          ? 6.0
          : 4.5;
      final labelTop = cell >= 58
          ? 5.0
          : cell >= 42
          ? 4.0
          : 3.5;
      final label = TextPainter(
        text: TextSpan(
          text: cage.label,
          style: TextStyle(
            color: AdventureColors.line,
            fontSize: size <= 5
                ? 12.5
                : size <= 7
                ? 10
                : 8.5,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.15,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: cell - labelLeft - 3);
      final labelOffset = Offset(
        anchor.column * cell + labelLeft,
        anchor.row * cell + labelTop,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            labelOffset.dx - 2,
            labelOffset.dy - 1,
            label.width + 4,
            label.height + 2,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = AdventureColors.paper.withValues(alpha: 0.78),
      );
      label.paint(canvas, labelOffset);
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1.5, 1.5, canvasSize.width - 3, canvasSize.height - 3),
        const Radius.circular(8),
      ),
      Paint()
        ..color = AdventureColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) =>
      oldDelegate.selected != selected ||
      oldDelegate.cages != cages ||
      oldDelegate.conflicts != conflicts ||
      oldDelegate.hintCells != hintCells ||
      oldDelegate.glowingCages != glowingCages ||
      oldDelegate.selectedCage != selectedCage;
}
