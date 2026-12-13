import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

void main() {
  group('longestSimplePath', () {
    // A -> B -> D costs 2, A -> C -> D costs 6, A -> B -> C -> D costs 7.
    const graph = {
      'A': [('B', 1), ('C', 1)],
      'B': [('D', 1), ('C', 1)],
      'C': [('D', 5)],
    };
    Iterable<(String, int)> edges(String n) => graph[n] ?? const [];

    test('finds the most expensive route', () {
      final result = longestSimplePath('A', edges, isGoal: (n) => n == 'D');
      expect(result!.cost, 7);
      expect(result.path, ['A', 'B', 'C', 'D']);
    });

    test('never revisits a node in a cycle', () {
      // Undirected triangle plus a tail: A - B - C - A, C - D.
      const undirected = {
        'A': [('B', 1), ('C', 1)],
        'B': [('A', 1), ('C', 1)],
        'C': [('A', 1), ('B', 1), ('D', 1)],
        'D': [('C', 1)],
      };
      final result = longestSimplePath(
        'A',
        (n) => undirected[n] ?? const [],
        isGoal: (n) => n == 'D',
      );
      expect(result!.path, ['A', 'B', 'C', 'D']);
    });

    test('returns null when the goal cannot be reached', () {
      expect(longestSimplePath('D', edges, isGoal: (n) => n == 'A'), isNull);
    });

    test('stops at the start when the start is a goal', () {
      final result = longestSimplePath('A', edges, isGoal: (n) => n == 'A');
      expect(result!.cost, 0);
      expect(result.path, ['A']);
    });
  });

  group('contractGraph', () {
    test('turns corridors into weighted edges', () {
      // A corridor 0 - 1 - 2 - 3 - 4 with a junction at 2 leading to 5 - 6.
      const neighbors = {
        0: [1],
        1: [0, 2],
        2: [1, 3, 5],
        3: [2, 4],
        4: [3],
        5: [2, 6],
        6: [5],
      };
      Iterable<(int, int)> edges(int n) => neighbors[n]!.map((m) => (m, 1));

      final contracted = contractGraph([0, 2, 4, 6], edges);
      expect(contracted, {
        0: {2: 2},
        2: {0: 2, 4: 2, 6: 2},
        4: {2: 2},
        6: {2: 2},
      });

      // The contracted graph can be searched in place of the original.
      final longest = longestSimplePath(
        0,
        (n) => contracted[n]!.entries.map((e) => (e.key, e.value)),
        isGoal: (n) => n == 6,
      );
      expect(longest!.cost, 4);
    });

    test('keeps the cheaper of two corridors between kept nodes', () {
      // 'a' to 'b' directly through 'x' costs 2, around through 'y' and 'z'
      // costs 3. Reaching 'x' again by a longer route must not win.
      const neighbors = {
        'a': ['x', 'y'],
        'x': ['a', 'b'],
        'y': ['a', 'z'],
        'z': ['y', 'b'],
        'b': ['x', 'z'],
      };
      final contracted = contractGraph(
        ['a', 'b'],
        (n) => neighbors[n]!.map((m) => (m, 1)),
      );
      expect(contracted, {
        'a': {'b': 2},
        'b': {'a': 2},
      });
    });
  });
}
