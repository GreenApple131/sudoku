import 'dart:typed_data';

/// Cell indexing and unit tables for a 9×9 grid.
///
/// Cells are indexed 0..80 in row-major order. A unit is a row, a column
/// or a 3×3 box.
abstract final class Units {
  static const int size = 9;
  static const int cellCount = 81;

  static int cellAt(int row, int col) => row * size + col;

  /// Row of each cell.
  static final Uint8List rowOf = Uint8List.fromList([
    for (var cell = 0; cell < cellCount; cell++) cell ~/ size,
  ]);

  /// Column of each cell.
  static final Uint8List colOf = Uint8List.fromList([
    for (var cell = 0; cell < cellCount; cell++) cell % size,
  ]);

  /// Box of each cell; boxes are numbered row-major, 0..8.
  static final Uint8List boxOf = Uint8List.fromList([
    for (var cell = 0; cell < cellCount; cell++)
      (cell ~/ 27) * 3 + (cell % size) ~/ 3,
  ]);

  /// Cells of each row.
  static final List<List<int>> rows = List.unmodifiable([
    for (var row = 0; row < size; row++)
      List<int>.unmodifiable([
        for (var col = 0; col < size; col++) cellAt(row, col),
      ]),
  ]);

  /// Cells of each column.
  static final List<List<int>> cols = List.unmodifiable([
    for (var col = 0; col < size; col++)
      List<int>.unmodifiable([
        for (var row = 0; row < size; row++) cellAt(row, col),
      ]),
  ]);

  /// Cells of each box.
  static final List<List<int>> boxes = List.unmodifiable([
    for (var box = 0; box < size; box++)
      List<int>.unmodifiable([
        for (var cell = 0; cell < cellCount; cell++)
          if (boxOf[cell] == box) cell,
      ]),
  ]);

  /// All 27 units: rows, then columns, then boxes.
  static final List<List<int>> all = List.unmodifiable([
    ...rows,
    ...cols,
    ...boxes,
  ]);

  /// The 20 other cells that share a row, column or box with each cell.
  static final List<List<int>> peers = List.unmodifiable([
    for (var cell = 0; cell < cellCount; cell++)
      List<int>.unmodifiable([
        for (var other = 0; other < cellCount; other++)
          if (other != cell &&
              (rowOf[other] == rowOf[cell] ||
                  colOf[other] == colOf[cell] ||
                  boxOf[other] == boxOf[cell]))
            other,
      ]),
  ]);
}
