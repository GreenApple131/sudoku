// Measures puzzle generation time per difficulty level.
//
// JIT:  dart run tool/benchmark_generator.dart [count]
// AOT:  dart compile exe tool/benchmark_generator.dart -o build/bench && build/bench
import 'dart:io';

import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';

void main(List<String> args) {
  final count = args.isEmpty ? 200 : int.parse(args.first);

  // Warm up so that JIT compilation does not skew the first level.
  for (var seed = 0; seed < 20; seed++) {
    Generator.generate(Difficulty.values[seed % 4], seed: -1 - seed);
  }

  stdout.writeln('$count puzzles per level, time in ms');
  stdout.writeln(
    '${'level'.padRight(8)}${'mean'.padLeft(8)}${'median'.padLeft(8)}'
    '${'p95'.padLeft(8)}${'max'.padLeft(8)}${'givens'.padLeft(10)}',
  );
  for (final difficulty in Difficulty.values) {
    final times = <double>[];
    var minGivens = 81;
    var maxGivens = 0;
    for (var seed = 1; seed <= count; seed++) {
      final watch = Stopwatch()..start();
      final puzzle = Generator.generate(difficulty, seed: seed);
      times.add(watch.elapsedMicroseconds / 1000);
      final givens = puzzle.givens.filledCount;
      if (givens < minGivens) minGivens = givens;
      if (givens > maxGivens) maxGivens = givens;
    }
    times.sort();
    final mean = times.reduce((a, b) => a + b) / times.length;
    double at(double q) => times[((times.length - 1) * q).round()];
    String ms(double value) => value.toStringAsFixed(1).padLeft(8);
    stdout.writeln(
      '${difficulty.name.padRight(8)}${ms(mean)}${ms(at(0.5))}'
      '${ms(at(0.95))}${ms(times.last)}${'$minGivens–$maxGivens'.padLeft(10)}',
    );
  }
}
