import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/digit_mask.dart';

void main() {
  test('maps digits to bits', () {
    expect(DigitMask.of(1), 0x001);
    expect(DigitMask.of(9), 0x100);
    expect(DigitMask.all, DigitMask.of(1) * 0x1FF);
  });

  test('counts digits and finds the first one', () {
    final mask = DigitMask.of(3) | DigitMask.of(5) | DigitMask.of(9);
    expect(DigitMask.count(mask), 3);
    expect(DigitMask.count(0), 0);
    expect(DigitMask.count(DigitMask.all), 9);
    expect(DigitMask.first(mask), 3);
    expect(DigitMask.first(DigitMask.of(9)), 9);
    expect(DigitMask.digits(mask), [3, 5, 9]);
    expect(DigitMask.digits(0), isEmpty);
  });
}
