import 'dart:math';

import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

typedef Pos = (int, int);

/// A reindeer's (row, col, facing) where facing indexes [_directions].
typedef State = (int, int, int);

/// Open squares of a character grid, and the S and E squares.
({Set<Pos> open, Pos start, Pos end}) parseMaze(String maze) {
  final open = <Pos>{};
  late Pos start;
  late Pos end;
  final lines = maze.trim().split('\n');
  for (var row = 0; row < lines.length; row++) {
    for (var col = 0; col < lines[row].length; col++) {
      final char = lines[row][col];
      if (char == '#') continue;
      open.add((row, col));
      if (char == 'S') start = (row, col);
      if (char == 'E') end = (row, col);
    }
  }
  return (open: open, start: start, end: end);
}

const _directions = [(-1, 0), (0, 1), (1, 0), (0, -1)];

// 2024 day 16 first example: 7036 points, 45 tiles on some best path.
const _reindeerMaze = '''
###############
#.......#....E#
#.#.###.#.###.#
#.....#.#...#.#
#.###.#####.#.#
#.#.#.......#.#
#.#.#####.###.#
#...........#.#
###.#.#####.#.#
#...#.....#.#.#
#.#.#.###.#.#.#
#.....#...#.#.#
#.###.#.#.#.#.#
#S..#.....#...#
###############
''';

void main() {
  group('breadthFirstSearch', () {
    // 0 -> 1 -> 2 -> 3 -> 4 -> 5
    Iterable<int> line(int n) => n < 5 ? [n + 1] : const [];

    test('finds distances and a path', () {
      final result = breadthFirstSearch([0], line);
      expect(result.distanceTo(5), 5);
      expect(result.pathTo(5), [0, 1, 2, 3, 4, 5]);
      expect(result.distances.length, 6);
      expect(result.goals, isEmpty);
    });

    test('stops at the goal', () {
      final result = breadthFirstSearch([0], line, isGoal: (n) => n == 3);
      expect(result.goals, {3});
      expect(result.goalDistance, 3);
      expect(result.path, [0, 1, 2, 3]);
      expect(result.reached(4), isFalse);
    });

    test('respects maxDistance', () {
      final result = breadthFirstSearch([0], line, maxDistance: 2);
      expect(result.distances.keys, unorderedEquals([0, 1, 2]));
    });

    test('accepts several starts', () {
      final result = breadthFirstSearch([0, 3], line);
      expect(result.distanceTo(4), 1);
      expect(result.pathTo(4), [3, 4]);
    });

    test('returns null for unreachable nodes', () {
      final result = breadthFirstSearch([3], line);
      expect(result.pathTo(0), isNull);
      expect(result.distanceTo(0), isNull);
    });

    test('keeps every shortest path', () {
      // A diamond: A -> B -> D and A -> C -> D
      const graph = {
        'A': ['B', 'C'],
        'B': ['D'],
        'C': ['D'],
      };
      final result = breadthFirstSearch(['A'], (n) => graph[n] ?? const []);
      expect(result.predecessorsOf('D'), {'B', 'C'});
      expect(
        result.allPathsTo('D'),
        unorderedEquals([
          ['A', 'B', 'D'],
          ['A', 'C', 'D'],
        ]),
      );
      expect(result.nodesOnShortestPaths(['D']), {'A', 'B', 'C', 'D'});
    });

    test('finds every goal tied at the lowest distance', () {
      // 0 branches to 1 and 2, both goals at distance 1; 3 is farther.
      const graph = {
        0: [1, 2],
        1: [3],
      };
      final result = breadthFirstSearch(
        [0],
        (n) => graph[n] ?? const [],
        isGoal: (n) => n > 0,
      );
      expect(result.goals, {1, 2});
      expect(result.goalDistance, 1);
    });

    test('walks a grid maze', () {
      final maze = parseMaze('''
#######
#S..#.#
#.#.#.#
#.#...#
#...#E#
#######
''');
      final result = breadthFirstSearch<Pos>(
        [maze.start],
        (p) => _directions
            .map((d) => (p.$1 + d.$1, p.$2 + d.$2))
            .where(maze.open.contains),
        isGoal: (p) => p == maze.end,
      );
      expect(result.goalDistance, 7);
      expect(result.path!.first, maze.start);
      expect(result.path!.last, maze.end);
      expect(result.path!.length, 8);
    });
  });

  group('dijkstra', () {
    test('prefers the cheaper route over the shorter one', () {
      const graph = {
        'A': [('C', 10), ('B', 1)],
        'B': [('C', 2)],
      };
      final result = dijkstra(['A'], (n) => graph[n] ?? const []);
      expect(result.distanceTo('C'), 3);
      expect(result.pathTo('C'), ['A', 'B', 'C']);
    });

    test('rejects negative costs', () {
      expect(
        () => dijkstra(['A'], (n) => n == 'A' ? [('B', -1)] : const []),
        throwsArgumentError,
      );
    });

    test('handles zero cost edges between starts', () {
      final result = dijkstra(
        ['A', 'B'],
        (n) => n == 'A' ? [('B', 0)] : const [],
      );
      expect(result.distanceTo('B'), 0);
      expect(result.pathTo('B'), ['B']);
    });

    test('allPathsTo does not loop around zero cost cycles', () {
      // s -> a costs 1; a and b reach each other for free.
      const graph = {
        's': [('a', 1)],
        'a': [('b', 0)],
        'b': [('a', 0)],
      };
      final result = dijkstra(['s'], (n) => graph[n] ?? const []);
      expect(result.allPathsTo('b'), [
        ['s', 'a', 'b'],
      ]);
      expect(result.allPathsTo('s'), [
        ['s'],
      ]);
    });

    test('respects maxDistance', () {
      final result = dijkstra(
        [0],
        (n) => [(n + 1, 3)],
        maxDistance: 7,
      );
      expect(result.distances.keys, unorderedEquals([0, 1, 2]));
    });

    test('matches Bellman-Ford on random graphs', () {
      final random = Random(16);
      for (var trial = 0; trial < 50; trial++) {
        const size = 10;
        final graph = {
          for (var i = 0; i < size; i++)
            i: [
              for (var j = 0; j < size; j++)
                if (i != j && random.nextInt(4) == 0) (j, random.nextInt(6)),
            ],
        };
        final result = dijkstra([0], (n) => graph[n]!);

        // Bellman-Ford: relax every edge size - 1 times.
        final expected = <int, int>{0: 0};
        for (var round = 1; round < size; round++) {
          for (final MapEntry(key: from, value: out) in graph.entries) {
            final base = expected[from];
            if (base == null) continue;
            for (final (to, cost) in out) {
              if (expected[to] == null || base + cost < expected[to]!) {
                expected[to] = base + cost;
              }
            }
          }
        }

        expect(result.distances, expected, reason: 'trial $trial');
        // Every reported path really costs the reported distance.
        for (final node in expected.keys) {
          for (final path in result.allPathsTo(node)) {
            var cost = 0;
            for (var i = 1; i < path.length; i++) {
              cost += graph[path[i - 1]]!
                  .where((e) => e.$1 == path[i])
                  .map((e) => e.$2)
                  .reduce(min);
            }
            expect(cost, expected[node], reason: 'trial $trial path $path');
          }
        }
      }
    });

    test('solves the 2024 day 16 reindeer maze example', () {
      final maze = parseMaze(_reindeerMaze);
      // Moving forward costs 1, turning costs 1000.
      Iterable<(State, int)> moves(State s) sync* {
        final (row, col, facing) = s;
        final (dr, dc) = _directions[facing];
        if (maze.open.contains((row + dr, col + dc))) {
          yield ((row + dr, col + dc, facing), 1);
        }
        yield ((row, col, (facing + 1) % 4), 1000);
        yield ((row, col, (facing + 3) % 4), 1000);
      }

      final result = dijkstra<State>(
        [(maze.start.$1, maze.start.$2, 1)], // facing east
        moves,
        isGoal: (s) => (s.$1, s.$2) == maze.end,
      );
      expect(result.goalDistance, 7036);
      final tiles = result.nodesOnShortestPaths().map((s) => (s.$1, s.$2));
      expect(tiles.toSet().length, 45);
    });
  });

  group('aStar', () {
    test('matches dijkstra on an open grid', () {
      const size = 20;
      const goal = (0, 10);
      Iterable<(Pos, int)> moves(Pos p) => _directions
          .map((d) => (p.$1 + d.$1, p.$2 + d.$2))
          .where((n) => n.$1 >= 0 && n.$2 >= 0 && n.$1 < size && n.$2 < size)
          .map((n) => (n, 1));
      int manhattan(Pos p) => (goal.$1 - p.$1).abs() + (goal.$2 - p.$2).abs();

      final guided = aStar<Pos>(
        [(0, 0)],
        moves,
        heuristic: manhattan,
        isGoal: (p) => p == goal,
      );
      final plain = dijkstra<Pos>([(0, 0)], moves, isGoal: (p) => p == goal);

      expect(guided.goalDistance, 10);
      expect(guided.goalDistance, plain.goalDistance);
      // The heuristic means fewer nodes have to be finished.
      expect(guided.distances.length, lessThan(plain.distances.length));
      // The only shortest path is straight along the top row.
      expect(guided.nodesOnShortestPaths().length, 11);
    });
  });
}
