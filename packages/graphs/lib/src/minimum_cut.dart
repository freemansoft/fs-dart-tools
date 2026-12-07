// Copyright (c) 2026, Joe Freeman
// Use of this source code is governed by an
// MIT-style license that can be found in the LICENSE file.
//
// Global minimum cut of an undirected weighted graph.
// See https://en.wikipedia.org/wiki/Stoer%E2%80%93Wagner_algorithm

import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:fs_graphs/src/path_search.dart';

/// The cheapest way to split an undirected graph into two parts.
///
/// Uses the Stoer–Wagner algorithm. The result's `weight` is the total
/// weight of the edges that cross between the two parts, and `side` is the
/// set of nodes on one side of the cut. Which side is returned is not
/// defined; the other side is every node in [nodes] that is not in `side`.
///
/// * [nodes] every node in the graph.
/// * [edges] returns `(neighbor, weight)` pairs and must be symmetric: when
///   `a` lists `(b, w)` then `b` must list `(a, w)`. Weights must not be
///   negative.
///
/// Neighbors that are not in [nodes] are ignored, as are self loops. When a
/// node lists the same neighbor more than once the weights are added
/// together, so parallel edges count as one heavier edge.
///
/// Returns `null` when there are fewer than two nodes. A graph that is not
/// connected has a cut of weight 0, and `side` is then one of its connected
/// parts.
///
/// Runs in O(V·E·log V) time, fast enough for a few thousand nodes.
///
/// ```dart
/// // Two triangles joined by one edge of weight 2.
/// final graph = {
///   'a': [('b', 5), ('c', 5)],
///   'b': [('a', 5), ('c', 5)],
///   'c': [('a', 5), ('b', 5), ('d', 2)],
///   'd': [('c', 2), ('e', 5), ('f', 5)],
///   'e': [('d', 5), ('f', 5)],
///   'f': [('d', 5), ('e', 5)],
/// };
/// final cut = minimumCut(graph.keys, (n) => graph[n]!)!;
/// print(cut.weight); // 2
/// print(cut.side); // {a, b, c} or {d, e, f}
/// ```
({int weight, Set<T> side})? minimumCut<T extends Object>(
  Iterable<T> nodes,
  WeightedEdges<T> edges,
) {
  final originals = nodes.toSet().toList();
  final count = originals.length;
  if (count < 2) return null;
  final index = {for (var i = 0; i < count; i++) originals[i]: i};

  // adjacent[i][j] is the total weight of the edges between i and j. Edges
  // of weight 0 never change a cut, so they are left out.
  final adjacent = List.generate(count, (_) => <int, int>{});
  for (var i = 0; i < count; i++) {
    for (final (neighbor, weight) in edges(originals[i])) {
      if (weight < 0) {
        throw ArgumentError.value(
          weight,
          'weight',
          'Edge from ${originals[i]} to $neighbor has a negative weight',
        );
      }
      final j = index[neighbor];
      if (j == null || j == i || weight == 0) continue;
      adjacent[i][j] = (adjacent[i][j] ?? 0) + weight;
    }
  }

  final component = _componentOf(0, adjacent);
  if (component.length < count) {
    return (
      weight: 0,
      side: {for (final i in component) originals[i]},
    );
  }

  // groups[i] lists the original nodes merged into node i so far.
  final groups = [
    for (var i = 0; i < count; i++) [i],
  ];
  final active = List.generate(count, (i) => i);
  final added = List.filled(count, false);
  final key = List.filled(count, 0);
  var bestWeight = -1;
  var bestSide = <int>[];

  while (active.length > 1) {
    final (:previous, :last, :cutWeight) = _maximumAdjacencyOrder(
      active,
      adjacent,
      added,
      key,
    );
    if (bestWeight < 0 || cutWeight < bestWeight) {
      bestWeight = cutWeight;
      bestSide = List.of(groups[last]);
    }
    _merge(last, previous, adjacent, groups);
    active.remove(last);
  }

  return (
    weight: bestWeight,
    side: {for (final i in bestSide) originals[i]},
  );
}

/// [minimumCut] for a graph where every edge has weight 1.
///
/// The weight of the result is then the number of edges that have to be
/// removed to split the graph in two. [neighbors] must be symmetric: if `b`
/// is a neighbor of `a` then `a` is a neighbor of `b`. The other rules are
/// the same as for [minimumCut].
///
/// ```dart
/// final cut = minimumCutUnweighted(graph.keys, (n) => graph[n]!)!;
/// // Puzzles that cut three wires usually want the sizes of both halves.
/// print(cut.side.length * (graph.length - cut.side.length));
/// ```
({int weight, Set<T> side})? minimumCutUnweighted<T extends Object>(
  Iterable<T> nodes,
  Iterable<T> Function(T node) neighbors,
) => minimumCut(nodes, (node) => neighbors(node).map((n) => (n, 1)));

/// Every node reachable from [start].
Set<int> _componentOf(int start, List<Map<int, int>> adjacent) {
  final seen = {start};
  final pending = ListQueue.of([start]);
  while (pending.isNotEmpty) {
    for (final next in adjacent[pending.removeFirst()].keys) {
      if (seen.add(next)) pending.add(next);
    }
  }
  return seen;
}

/// One Stoer–Wagner phase over the [active] nodes.
///
/// Starting from the first active node, repeatedly adds the node most
/// tightly connected to everything added so far. Returns the last two nodes
/// added and the weight of the cut between the last node and the rest.
/// The graph must be connected.
({int previous, int last, int cutWeight}) _maximumAdjacencyOrder(
  List<int> active,
  List<Map<int, int>> adjacent,
  List<bool> added,
  List<int> key,
) {
  for (final node in active) {
    added[node] = false;
    key[node] = 0;
  }
  // Each entry is (connection to the added nodes, node). Entries are never
  // updated in place; a stale one is skipped when its key is out of date.
  final queue = HeapPriorityQueue<(int, int)>(
    (a, b) => b.$1.compareTo(a.$1),
  )..add((0, active.first));
  var previous = -1;
  var last = -1;
  var cutWeight = 0;
  var remaining = active.length;

  while (remaining > 0) {
    final (weight, node) = queue.removeFirst();
    if (added[node] || weight != key[node]) continue;
    added[node] = true;
    remaining--;
    previous = last;
    last = node;
    cutWeight = weight;
    for (final MapEntry(key: neighbor, value: edge) in adjacent[node].entries) {
      if (added[neighbor]) continue;
      final connection = key[neighbor] += edge;
      queue.add((connection, neighbor));
    }
  }
  return (previous: previous, last: last, cutWeight: cutWeight);
}

/// Merges node [from] into node [into], combining their edges.
void _merge(
  int from,
  int into,
  List<Map<int, int>> adjacent,
  List<List<int>> groups,
) {
  for (final MapEntry(key: neighbor, value: weight) in adjacent[from].entries) {
    adjacent[neighbor].remove(from);
    if (neighbor == into) continue;
    adjacent[into][neighbor] = (adjacent[into][neighbor] ?? 0) + weight;
    adjacent[neighbor][into] = (adjacent[neighbor][into] ?? 0) + weight;
  }
  adjacent[from].clear();
  groups[into].addAll(groups[from]);
  groups[from].clear();
}
