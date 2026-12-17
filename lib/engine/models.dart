enum CageOperator { add, subtract, multiply, divide, single, hidden }

class CellPosition implements Comparable<CellPosition> {
  const CellPosition(this.row, this.column);

  final int row;
  final int column;

  int get col => column;

  Map<String, int> toJson() => {'row': row, 'column': column};

  factory CellPosition.fromJson(Map<String, dynamic> json) {
    return CellPosition(json['row'] as int, json['column'] as int);
  }

  @override
  int compareTo(CellPosition other) {
    final rowComparison = row.compareTo(other.row);
    return rowComparison == 0 ? column.compareTo(other.column) : rowComparison;
  }

  @override
  bool operator ==(Object other) {
    return other is CellPosition && row == other.row && column == other.column;
  }

  @override
  int get hashCode => Object.hash(row, column);

  @override
  String toString() => '($row, $column)';
}

typedef CellCoord = CellPosition;

class Cage {
  Cage({required this.cells, required this.target, required this.operator})
    : assert(cells.isNotEmpty);

  final List<CellPosition> cells;
  final int target;
  final CageOperator operator;

  bool contains(CellPosition position) => cells.contains(position);

  Map<String, dynamic> toJson() => {
    'cells': cells.map((cell) => cell.toJson()).toList(),
    'target': target,
    'operator': operator.name,
  };

  factory Cage.fromJson(Map<String, dynamic> json) {
    return Cage(
      cells: (json['cells'] as List<dynamic>)
          .map(
            (cell) =>
                CellPosition.fromJson(Map<String, dynamic>.from(cell as Map)),
          )
          .toList(),
      target: json['target'] as int,
      operator: CageOperator.values.byName(json['operator'] as String),
    );
  }
}

class PuzzleOperation {
  PuzzleOperation({
    required this.position,
    required this.beforeValue,
    required this.afterValue,
    required Set<int> beforeNotes,
    required Set<int> afterNotes,
  }) : beforeNotes = Set.unmodifiable(beforeNotes),
       afterNotes = Set.unmodifiable(afterNotes);

  final CellPosition position;
  final int? beforeValue;
  final int? afterValue;
  final Set<int> beforeNotes;
  final Set<int> afterNotes;

  Map<String, dynamic> toJson() => {
    'position': position.toJson(),
    'beforeValue': beforeValue,
    'afterValue': afterValue,
    'beforeNotes': beforeNotes.toList()..sort(),
    'afterNotes': afterNotes.toList()..sort(),
  };

  factory PuzzleOperation.fromJson(Map<String, dynamic> json) {
    return PuzzleOperation(
      position: CellPosition.fromJson(
        Map<String, dynamic>.from(json['position'] as Map),
      ),
      beforeValue: json['beforeValue'] as int?,
      afterValue: json['afterValue'] as int?,
      beforeNotes: Set<int>.from(json['beforeNotes'] as List<dynamic>),
      afterNotes: Set<int>.from(json['afterNotes'] as List<dynamic>),
    );
  }
}

typedef UndoOperation = PuzzleOperation;

class Puzzle {
  Puzzle({
    required this.size,
    required List<Cage> cages,
    required List<List<int>> solution,
    List<List<int?>>? playerState,
    List<List<Set<int>>>? notes,
    List<PuzzleOperation>? undoStack,
  }) : cages = List.unmodifiable(cages),
       solution = _copySolution(solution),
       playerState = playerState == null
           ? List.generate(size, (_) => List<int?>.filled(size, null))
           : _copyPlayerState(playerState),
       notes = notes == null
           ? List.generate(size, (_) => List.generate(size, (_) => <int>{}))
           : _copyNotes(notes),
       undoStack = List<PuzzleOperation>.from(undoStack ?? const []) {
    _validate();
  }

  final int size;
  final List<Cage> cages;
  final List<List<int>> solution;
  final List<List<int?>> playerState;
  final List<List<Set<int>>> notes;
  final List<PuzzleOperation> undoStack;

  List<List<int?>> get board => playerState;

  bool get isComplete {
    for (var row = 0; row < size; row++) {
      for (var column = 0; column < size; column++) {
        if (playerState[row][column] != solution[row][column]) {
          return false;
        }
      }
    }
    return true;
  }

  Cage cageAt(CellPosition position) {
    return cages.firstWhere((cage) => cage.contains(position));
  }

  void setValue(CellPosition position, int? value, {bool record = true}) {
    _validatePosition(position);
    if (value != null && (value < 1 || value > size)) {
      throw RangeError.range(value, 1, size, 'value');
    }
    final beforeValue = playerState[position.row][position.column];
    final beforeNotes = Set<int>.from(notes[position.row][position.column]);
    final afterNotes = value == null ? beforeNotes : <int>{};
    if (beforeValue == value && _setsEqual(beforeNotes, afterNotes)) {
      return;
    }
    playerState[position.row][position.column] = value;
    notes[position.row][position.column]
      ..clear()
      ..addAll(afterNotes);
    if (record) {
      undoStack.add(
        PuzzleOperation(
          position: position,
          beforeValue: beforeValue,
          afterValue: value,
          beforeNotes: beforeNotes,
          afterNotes: afterNotes,
        ),
      );
    }
  }

  void toggleNote(CellPosition position, int value, {bool record = true}) {
    _validatePosition(position);
    if (value < 1 || value > size) {
      throw RangeError.range(value, 1, size, 'value');
    }
    final beforeValue = playerState[position.row][position.column];
    final beforeNotes = Set<int>.from(notes[position.row][position.column]);
    final afterNotes = Set<int>.from(beforeNotes);
    if (!afterNotes.remove(value)) {
      afterNotes.add(value);
    }
    playerState[position.row][position.column] = null;
    notes[position.row][position.column]
      ..clear()
      ..addAll(afterNotes);
    if (record) {
      undoStack.add(
        PuzzleOperation(
          position: position,
          beforeValue: beforeValue,
          afterValue: null,
          beforeNotes: beforeNotes,
          afterNotes: afterNotes,
        ),
      );
    }
  }

  bool undo() {
    if (undoStack.isEmpty) {
      return false;
    }
    final operation = undoStack.removeLast();
    final position = operation.position;
    playerState[position.row][position.column] = operation.beforeValue;
    notes[position.row][position.column]
      ..clear()
      ..addAll(operation.beforeNotes);
    return true;
  }

  void clearHistory() => undoStack.clear();

  Puzzle copyWith({
    List<Cage>? cages,
    List<List<int>>? solution,
    List<List<int?>>? playerState,
    List<List<Set<int>>>? notes,
    List<PuzzleOperation>? undoStack,
  }) {
    return Puzzle(
      size: size,
      cages: cages ?? this.cages,
      solution: solution ?? this.solution,
      playerState: playerState ?? this.playerState,
      notes: notes ?? this.notes,
      undoStack: undoStack ?? this.undoStack,
    );
  }

  Map<String, dynamic> toJson() => {
    'size': size,
    'cages': cages.map((cage) => cage.toJson()).toList(),
    'solution': solution.map((row) => row.toList()).toList(),
    'playerState': playerState.map((row) => row.toList()).toList(),
    'notes': notes
        .map(
          (row) => row.map((cellNotes) => cellNotes.toList()..sort()).toList(),
        )
        .toList(),
    'undoStack': undoStack.map((operation) => operation.toJson()).toList(),
  };

  factory Puzzle.fromJson(Map<String, dynamic> json) {
    final size = json['size'] as int;
    return Puzzle(
      size: size,
      cages: (json['cages'] as List<dynamic>)
          .map((cage) => Cage.fromJson(Map<String, dynamic>.from(cage as Map)))
          .toList(),
      solution: (json['solution'] as List<dynamic>)
          .map((row) => List<int>.from(row as List<dynamic>))
          .toList(),
      playerState: (json['playerState'] as List<dynamic>?)
          ?.map(
            (row) =>
                (row as List<dynamic>).map((value) => value as int?).toList(),
          )
          .toList(),
      notes: (json['notes'] as List<dynamic>?)
          ?.map(
            (row) => (row as List<dynamic>)
                .map((values) => Set<int>.from(values as List<dynamic>))
                .toList(),
          )
          .toList(),
      undoStack: (json['undoStack'] as List<dynamic>?)
          ?.map(
            (operation) => PuzzleOperation.fromJson(
              Map<String, dynamic>.from(operation as Map),
            ),
          )
          .toList(),
    );
  }

  void _validate() {
    if (size < 3 || size > 9) {
      throw RangeError.range(size, 3, 9, 'size');
    }
    if (solution.length != size ||
        playerState.length != size ||
        notes.length != size) {
      throw ArgumentError('All grids must have exactly $size rows.');
    }
    for (var row = 0; row < size; row++) {
      if (solution[row].length != size ||
          playerState[row].length != size ||
          notes[row].length != size) {
        throw ArgumentError('All grids must be $size × $size.');
      }
      for (var column = 0; column < size; column++) {
        final solvedValue = solution[row][column];
        final playerValue = playerState[row][column];
        if (solvedValue < 1 || solvedValue > size) {
          throw ArgumentError('Solution values must be between 1 and $size.');
        }
        if (playerValue != null && (playerValue < 1 || playerValue > size)) {
          throw ArgumentError('Player values must be between 1 and $size.');
        }
        if (notes[row][column].any((value) => value < 1 || value > size)) {
          throw ArgumentError('Notes must be between 1 and $size.');
        }
      }
    }

    final covered = <CellPosition>{};
    for (final cage in cages) {
      if (cage.target < 0) {
        throw ArgumentError('Cage targets cannot be negative.');
      }
      if (cage.operator == CageOperator.single && cage.cells.length != 1) {
        throw ArgumentError('A single cage must contain exactly one cell.');
      }
      for (final cell in cage.cells) {
        _validatePosition(cell);
        if (!covered.add(cell)) {
          throw ArgumentError('Cell $cell appears in more than one cage.');
        }
      }
    }
    if (covered.length != size * size) {
      throw ArgumentError('Cages must cover every board cell exactly once.');
    }
  }

  void _validatePosition(CellPosition position) {
    if (position.row < 0 ||
        position.row >= size ||
        position.column < 0 ||
        position.column >= size) {
      throw RangeError('Cell $position is outside a $size × $size board.');
    }
  }

  static List<List<int>> _copySolution(List<List<int>> source) {
    return source.map((row) => List<int>.from(row)).toList();
  }

  static List<List<int?>> _copyPlayerState(List<List<int?>> source) {
    return source.map((row) => List<int?>.from(row)).toList();
  }

  static List<List<Set<int>>> _copyNotes(List<List<Set<int>>> source) {
    return source
        .map((row) => row.map((values) => Set<int>.from(values)).toList())
        .toList();
  }

  static bool _setsEqual(Set<int> first, Set<int> second) {
    return first.length == second.length && first.containsAll(second);
  }
}
