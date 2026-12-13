import 'dart:math';

import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

/// Builds a symmetric weighted edge map from `(a, b, weight)` triples.
Map<T, List<(T, int)>> weighted<T>(List<(T, T, int)> triples) {
  final graph = <T, List<(T, int)>>{};
  for (final (a, b, weight) in triples) {
    (graph[a] ??= []).add((b, weight));
    (graph[b] ??= []).add((a, weight));
  }
  return graph;
}

/// Builds a symmetric neighbor map from `(a, b)` pairs.
Map<T, Set<T>> undirected<T>(Iterable<(T, T)> pairs) {
  final graph = <T, Set<T>>{};
  for (final (a, b) in pairs) {
    (graph[a] ??= {}).add(b);
    (graph[b] ??= {}).add(a);
  }
  return graph;
}

/// Every pair of distinct nodes in [nodes], for building cliques.
Iterable<(T, T)> allPairs<T>(List<T> nodes) sync* {
  for (var i = 0; i < nodes.length; i++) {
    for (var j = i + 1; j < nodes.length; j++) {
      yield (nodes[i], nodes[j]);
    }
  }
}

/// A ring of [size] nodes starting at [first], plus two random chords from
/// every node, so no small cut exists inside it.
Iterable<(int, int)> randomHalf(int first, int size, Random random) sync* {
  final pairs = <(int, int)>{};
  for (var i = 0; i < size; i++) {
    pairs.add((first + i, first + (i + 1) % size));
    var chords = 0;
    while (chords < 2) {
      final j = random.nextInt(size);
      if (j == i) continue;
      if (pairs.add((first + i, first + j))) chords++;
    }
  }
  yield* pairs;
}

void main() {
  group('minimumCut', () {
    test('solves the example from the Stoer–Wagner paper', () {
      final graph = weighted([
        (1, 2, 2),
        (1, 5, 3),
        (2, 3, 3),
        (2, 5, 2),
        (2, 6, 2),
        (3, 4, 4),
        (3, 7, 2),
        (4, 7, 2),
        (4, 8, 2),
        (5, 6, 3),
        (6, 7, 1),
        (7, 8, 3),
      ]);
      final cut = minimumCut(graph.keys, (n) => graph[n]!)!;
      expect(cut.weight, 4);
      expect(
        cut.side,
        anyOf(equals({1, 2, 5, 6}), equals({3, 4, 7, 8})),
      );
    });

    test('adds the weights of parallel edges', () {
      // a-b twice (1 + 1) is cheaper to cut than b-c once (3).
      final graph = weighted([
        ('a', 'b', 1),
        ('a', 'b', 1),
        ('b', 'c', 3),
      ]);
      final cut = minimumCut(graph.keys, (n) => graph[n]!)!;
      expect(cut.weight, 2);
      expect(cut.side, anyOf(equals({'a'}), equals({'b', 'c'})));
    });

    test('ignores self loops and neighbors outside the nodes', () {
      final graph = weighted([
        ('a', 'a', 100),
        ('a', 'b', 5),
        ('b', 'outside', 1),
      ]);
      final cut = minimumCut(['a', 'b'], (n) => graph[n]!)!;
      expect(cut.weight, 5);
    });

    test('returns weight 0 and one component for a disconnected graph', () {
      final graph = weighted([
        ('a', 'b', 4),
        ('c', 'd', 4),
      ]);
      final cut = minimumCut(graph.keys, (n) => graph[n]!)!;
      expect(cut.weight, 0);
      expect(cut.side, anyOf(equals({'a', 'b'}), equals({'c', 'd'})));
    });

    test('returns null for fewer than two nodes', () {
      expect(minimumCut(<String>[], (_) => <(String, int)>[]), isNull);
      expect(minimumCut(['x'], (_) => <(String, int)>[]), isNull);
      // Duplicates count once.
      expect(minimumCut(['x', 'x'], (_) => <(String, int)>[]), isNull);
    });

    test('matches a brute force search on random graphs', () {
      final random = Random(25);
      for (var trial = 0; trial < 50; trial++) {
        const size = 7;
        final triples = [
          for (var i = 0; i < size; i++)
            for (var j = i + 1; j < size; j++)
              if (random.nextInt(3) > 0) (i, j, random.nextInt(5)),
        ];
        final graph = weighted(triples);
        final nodes = List.generate(size, (i) => i);
        final cut = minimumCut(nodes, (n) => graph[n] ?? const [])!;

        int crossing(Set<int> side) => triples
            .where((t) => side.contains(t.$1) != side.contains(t.$2))
            .fold(0, (sum, t) => sum + t.$3);
        // Node 0 on one side covers every split exactly once.
        final bruteForce = [
          for (var mask = 0; mask < (1 << (size - 1)) - 1; mask++)
            crossing({
              0,
              for (var i = 1; i < size; i++)
                if (mask & (1 << (i - 1)) != 0) i,
            }),
        ].reduce(min);

        expect(cut.weight, bruteForce, reason: 'trial $trial');
        expect(crossing(cut.side), cut.weight, reason: 'trial $trial');
        expect(cut.side, isNotEmpty);
        expect(cut.side.length, lessThan(size));
      }
    });

    test('rejects negative weights', () {
      final graph = weighted([('a', 'b', -1)]);
      expect(
        () => minimumCut(graph.keys, (n) => graph[n]!),
        throwsArgumentError,
      );
    });
  });

  group('minimumCutUnweighted', () {
    test('separates two cliques joined by three edges', () {
      final left = List.generate(6, (i) => 'L$i');
      final right = List.generate(6, (i) => 'R$i');
      final graph = undirected([
        ...allPairs(left),
        ...allPairs(right),
        ('L0', 'R0'),
        ('L1', 'R1'),
        ('L2', 'R2'),
      ]);
      final cut = minimumCutUnweighted(graph.keys, (n) => graph[n]!)!;
      expect(cut.weight, 3);
      expect(cut.side, anyOf(equals(left.toSet()), equals(right.toSet())));
    });

    test(
      'handles an Advent of Code 2023 day 25 sized graph quickly',
      () {
        const half = 750;
        final random = Random(2023);
        final graph = undirected([
          ...randomHalf(0, half, random),
          ...randomHalf(half, half, random),
          (0, half),
          (250, half + 250),
          (500, half + 500),
        ]);
        final cut = minimumCutUnweighted(graph.keys, (n) => graph[n]!)!;

        expect(cut.weight, 3);
        expect(cut.side.length, half);
        expect(
          cut.side.every((n) => n < half) || cut.side.every((n) => n >= half),
          isTrue,
        );
      },
      // Takes about a second; a slow algorithm would take minutes.
      timeout: const Timeout(Duration(seconds: 30)),
    );
  });
}
