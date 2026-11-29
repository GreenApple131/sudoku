import 'dart:typed_data';

/// Helpers for 9-bit digit sets, where bit `d - 1` stands for digit `d`.
abstract final class DigitMask {
  /// Every digit 1–9.
  static const int all = 0x1FF;

  static int of(int digit) => 1 << (digit - 1);

  /// Number of digits in [mask].
  static int count(int mask) => _counts[mask];

  /// The smallest digit in a non-empty [mask].
  static int first(int mask) => _firsts[mask];

  /// The digits in [mask] in ascending order.
  static List<int> digits(int mask) => [
    for (var digit = 1; digit <= 9; digit++)
      if (mask & of(digit) != 0) digit,
  ];

  static final Uint8List _counts = Uint8List.fromList([
    for (var mask = 0; mask <= all; mask++) _countBits(mask),
  ]);

  static final Uint8List _firsts = Uint8List.fromList([
    for (var mask = 0; mask <= all; mask++)
      mask == 0 ? 0 : _countBits((mask & -mask) - 1) + 1,
  ]);

  static int _countBits(int mask) {
    var count = 0;
    for (var rest = mask; rest != 0; rest &= rest - 1) {
      count++;
    }
    return count;
  }
}
