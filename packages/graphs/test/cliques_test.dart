import 'dart:math';

import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

/// Every maximal clique, found by checking every subset of nodes.
List<Set<int>> bruteForceMaximalCliques(List<Set<int>> adjacent) {
  final size = adjacent.length;
  bool isClique(Set<int> nodes) =>
      nodes.every((a) => nodes.every((b) => a == b || adjacent[a].contains(b)));
  final cliques = <Set<int>>[];
  for (var mask = 1; mask < 1 << size; mask++) {
    final nodes = {
      for (var i = 0; i < size; i++)
        if (mask & (1 << i) != 0) i,
    };
    final canGrow = Iterable<int>.generate(size).any(
      (i) => !nodes.contains(i) && isClique({...nodes, i}),
    );
    if (isClique(nodes) && !canGrow) cliques.add(nodes);
  }
  return cliques;
}

/// Builds a symmetric neighbor map from `a-b` pairs.
Map<String, Set<String>> undirected(String pairs) {
  final graph = <String, Set<String>>{};
  for (final pair in pairs.trim().split(RegExp(r'\s+'))) {
    final [a, b] = pair.split('-');
    (graph[a] ??= {}).add(b);
    (graph[b] ??= {}).add(a);
  }
  return graph;
}

// 2024 day 23 example network.
const _lanParty = '''
kh-tc qp-kh de-cg ka-co yn-aq qp-ub cg-tb vc-aq tb-ka wh-tc yn-cg kh-ub
ta-co de-co tc-td tb-wq wh-td ta-ka td-qp aq-cg wq-ub ub-vc de-ta wq-aq
wq-vc wh-yn ka-de kh-ta co-tc wh-qp tb-vc td-yn
''';

void main() {
  group('maximalCliques', () {
    test('finds a triangle and a pendant edge', () {
      final graph = undirected('a-b b-c a-c c-d');
      final cliques = maximalCliques(graph.keys, (n) => graph[n]!);
      expect(
        cliques,
        unorderedEquals([
          {'a', 'b', 'c'},
          {'c', 'd'},
        ]),
      );
    });

    test('returns nothing for an empty graph', () {
      expect(maximalCliques(<String>[], (_) => <String>[]), isEmpty);
      expect(maximumClique(<String>[], (_) => <String>[]), isEmpty);
    });

    test('reports a node with no neighbors as its own clique', () {
      expect(
        maximalCliques(['x'], (_) => <String>[]),
        [
          {'x'},
        ],
      );
    });

    test('ignores self loops and neighbors outside the nodes', () {
      final graph = undirected('a-a a-b b-outside');
      final cliques = maximalCliques(['a', 'b'], (n) => graph[n]!);
      expect(cliques, [
        {'a', 'b'},
      ]);
    });

    test('matches a brute force search on random graphs', () {
      final random = Random(23);
      for (var trial = 0; trial < 50; trial++) {
        const size = 8;
        final adjacent = List.generate(size, (_) => <int>{});
        for (var i = 0; i < size; i++) {
          for (var j = i + 1; j < size; j++) {
            if (random.nextBool()) {
              adjacent[i].add(j);
              adjacent[j].add(i);
            }
          }
        }
        final nodes = List.generate(size, (i) => i);
        final cliques = maximalCliques(nodes, (n) => adjacent[n]);
        expect(
          cliques,
          unorderedEquals(bruteForceMaximalCliques(adjacent)),
          reason: 'trial $trial',
        );
        expect(
          maximumClique(nodes, (n) => adjacent[n]).length,
          cliques.map((c) => c.length).reduce(max),
        );
      }
    });
  });

  group('maximumClique', () {
    test('solves the 2024 day 23 example', () {
      final graph = undirected(_lanParty);
      final largest = maximumClique(graph.keys, (n) => graph[n]!);
      expect((largest.toList()..sort()).join(','), 'co,de,ka,ta');
    });
  });
}
