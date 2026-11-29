import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/units.dart';

void main() {
  test('every unit has nine distinct cells', () {
    expect(Units.all, hasLength(27));
    for (final unit in Units.all) {
      expect(unit.toSet(), hasLength(9));
    }
  });

  test('every cell belongs to exactly one row, column and box', () {
    for (var cell = 0; cell < Units.cellCount; cell++) {
      final containing = Units.all.where((unit) => unit.contains(cell));
      expect(containing, hasLength(3), reason: 'cell $cell');
      expect(Units.rows[Units.rowOf[cell]], contains(cell));
      expect(Units.cols[Units.colOf[cell]], contains(cell));
      expect(Units.boxes[Units.boxOf[cell]], contains(cell));
    }
  });

  test('boxes are numbered row-major', () {
    expect(Units.boxOf[Units.cellAt(0, 0)], 0);
    expect(Units.boxOf[Units.cellAt(0, 8)], 2);
    expect(Units.boxOf[Units.cellAt(4, 4)], 4);
    expect(Units.boxOf[Units.cellAt(8, 0)], 6);
    expect(Units.boxOf[Units.cellAt(8, 8)], 8);
    expect(Units.boxes[4], [30, 31, 32, 39, 40, 41, 48, 49, 50]);
  });

  test('every cell has 20 symmetric peers', () {
    for (var cell = 0; cell < Units.cellCount; cell++) {
      final peers = Units.peers[cell];
      expect(peers.toSet(), hasLength(20), reason: 'cell $cell');
      expect(peers, isNot(contains(cell)));
      for (final peer in peers) {
        expect(Units.peers[peer], contains(cell));
      }
    }
  });
}
