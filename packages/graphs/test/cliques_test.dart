import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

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
  });

  group('maximumClique', () {
    test('solves the 2024 day 23 example', () {
      final graph = undirected(_lanParty);
      final largest = maximumClique(graph.keys, (n) => graph[n]!);
      expect((largest.toList()..sort()).join(','), 'co,de,ka,ta');
    });
  });
}
