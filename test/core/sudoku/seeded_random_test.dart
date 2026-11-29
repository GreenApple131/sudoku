import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/seeded_random.dart';

List<int> firstValues(int seed, [int count = 100]) {
  final random = SeededRandom(seed);
  return [for (var i = 0; i < count; i++) random.nextUint32()];
}

void main() {
  test('repeats the same sequence for the same seed', () {
    expect(firstValues(42), firstValues(42));
    expect(firstValues(-7), firstValues(-7));
    expect(firstValues(1 << 40), firstValues(1 << 40));
  });

  test('gives different sequences for nearby seeds', () {
    expect(firstValues(0), isNot(firstValues(1)));
    expect(firstValues(1), isNot(firstValues(2)));
    // The high 32 bits of the seed matter too.
    expect(firstValues(1), isNot(firstValues(1 | (1 << 32))));
  });

  test('keeps the same sequence across SDK releases', () {
    // Regression snapshot: if this fails, every seed now yields different
    // puzzles. Change it only on purpose.
    expect(firstValues(0, 4), [1789933344, 44971166, 2521387044, 3848737593]);
  });

  test('stays within 32 bits', () {
    for (final value in firstValues(3, 1000)) {
      expect(value, inInclusiveRange(0, 0xFFFFFFFF));
    }
  });

  test('nextInt is in range and roughly uniform', () {
    final random = SeededRandom(5);
    final counts = List.filled(9, 0);
    for (var i = 0; i < 9000; i++) {
      counts[random.nextInt(9)]++;
    }
    for (final count in counts) {
      expect(count, inInclusiveRange(850, 1150));
    }
    expect(random.nextInt(1), 0);
    expect(() => random.nextInt(0), throwsRangeError);
  });

  test('shuffle keeps the elements and depends on the seed', () {
    List<int> shuffled(int seed) {
      final list = List.generate(20, (i) => i);
      SeededRandom(seed).shuffle(list);
      return list;
    }

    expect(shuffled(1).toSet(), Set<int>.from(List.generate(20, (i) => i)));
    expect(shuffled(1), shuffled(1));
    expect(shuffled(1), isNot(shuffled(2)));
  });
}
