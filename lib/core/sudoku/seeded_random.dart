/// A small deterministic random number generator (xoshiro128**).
///
/// Unlike `Random(seed)` from `dart:math`, whose sequence may change between
/// SDK releases, the same seed always yields the same numbers here. All
/// arithmetic stays within 32 bits, so results match on every platform.
final class SeededRandom {
  SeededRandom(int seed) {
    // Fold a 64-bit seed into 32 bits, then expand it with SplitMix32 so
    // that nearby seeds give unrelated states.
    var state = (seed & _mask) ^ _mul((seed >> 32) & _mask, 0x9E3779B9);
    int next() {
      state = (state + 0x9E3779B9) & _mask;
      var z = state;
      z = _mul(z ^ (z >>> 16), 0x21F0AAAD);
      z = _mul(z ^ (z >>> 15), 0x735A2D97);
      return z ^ (z >>> 15);
    }

    _s0 = next();
    _s1 = next();
    _s2 = next();
    _s3 = next();
    if ((_s0 | _s1 | _s2 | _s3) == 0) _s0 = 1;
  }

  static const int _mask = 0xFFFFFFFF;
  static const int _range = 0x100000000;

  late int _s0;
  late int _s1;
  late int _s2;
  late int _s3;

  /// The next unsigned 32-bit value.
  int nextUint32() {
    final result = _mul(_rotl(_mul(_s1, 5), 7), 9);
    final t = (_s1 << 9) & _mask;
    _s2 ^= _s0;
    _s3 ^= _s1;
    _s1 ^= _s2;
    _s0 ^= _s3;
    _s2 ^= t;
    _s3 = _rotl(_s3, 11);
    return result;
  }

  /// A uniformly distributed integer in `[0, max)`, for `0 < max <= 2^32`.
  int nextInt(int max) {
    if (max <= 0 || max > _range) {
      throw RangeError.range(max, 1, _range, 'max');
    }
    if (max & (max - 1) == 0) return nextUint32() & (max - 1);
    // Reject the top values that would make some results more likely.
    final limit = _range - _range % max;
    while (true) {
      final value = nextUint32();
      if (value < limit) return value % max;
    }
  }

  /// Shuffles [list] in place (Fisher–Yates).
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }

  static int _rotl(int x, int k) => ((x << k) | (x >>> (32 - k))) & _mask;

  /// 32-bit multiplication modulo 2^32, exact on every platform.
  static int _mul(int a, int b) {
    final aHigh = a >>> 16;
    final aLow = a & 0xFFFF;
    final bHigh = b >>> 16;
    final bLow = b & 0xFFFF;
    final cross = (aHigh * bLow + aLow * bHigh) & 0xFFFF;
    return ((cross << 16) + aLow * bLow) & _mask;
  }
}
