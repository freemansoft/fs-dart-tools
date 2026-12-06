// Copyright (c) 2026, Joe Freeman
// Use of this source code is governed by an
// MIT-style license that can be found in the LICENSE file.
//
// Longest simple path and graph contraction.
//
// Finding the longest path that never revisits a node is NP-hard, so this is
// a brute force depth first search. It is practical on small graphs. Large
// maze-like graphs are usually made small first with [contractGraph], which
// replaces each corridor with a single weighted edge.

import 'dart:collection';

import 'package:fs_graphs/src/path_search.dart';

/// The most expensive path from [start] to a node where [isGoal] is true
/// that never visits the same node twice.
///
/// Returns `null` when no goal can be reached.
///
/// Every simple path is tried, so the running time grows exponentially with
/// the number of branching points. Run [contractGraph] first on grids.
({int cost, List<T> path})? longestSimplePath<T extends Object>(
  T start,
  WeightedEdges<T> edges, {
  required bool Function(T node) isGoal,
}) {
  final onPath = <T>{start};
  final path = <T>[start];
  var bestCost = -1;
  List<T>? bestPath;

  void visit(T node, int cost) {
    if (isGoal(node)) {
      if (cost > bestCost) {
        bestCost = cost;
        bestPath = List.of(path);
      }
      return;
    }
    for (final (neighbor, edgeCost) in edges(node)) {
      if (!onPath.add(neighbor)) continue;
      path.add(neighbor);
      visit(neighbor, cost + edgeCost);
      path.removeLast();
      onPath.remove(neighbor);
    }
  }

  visit(start, 0);
  final found = bestPath;
  return found == null ? null : (cost: bestCost, path: found);
}

/// Shrinks a graph down to the [keep] nodes, joined by weighted edges.
///
/// For each kept node, walks outward without passing through any other kept
/// node and records the cheapest cost to each kept node it reaches. On a maze
/// where [keep] is the start, the end and every junction, each corridor
/// becomes one edge whose cost is the corridor's length.
///
/// The returned map works as an `edges` function:
/// `(node) => contracted[node]!.entries.map((e) => (e.key, e.value))`.
Map<T, Map<T, int>> contractGraph<T extends Object>(
  Iterable<T> keep,
  WeightedEdges<T> edges,
) {
  final keepSet = keep.toSet();
  final contracted = <T, Map<T, int>>{};

  for (final from in keepSet) {
    final reachable = <T, int>{};
    final distances = <T, int>{from: 0};
    final pending = ListQueue<T>()..add(from);
    while (pending.isNotEmpty) {
      final node = pending.removeFirst();
      final distance = distances[node]!;
      for (final (neighbor, cost) in edges(node)) {
        if (neighbor == from) continue;
        final nextDistance = distance + cost;
        if (keepSet.contains(neighbor)) {
          final known = reachable[neighbor];
          if (known == null || nextDistance < known) {
            reachable[neighbor] = nextDistance;
          }
          continue;
        }
        final known = distances[neighbor];
        if (known == null || nextDistance < known) {
          distances[neighbor] = nextDistance;
          pending.add(neighbor);
        }
      }
    }
    contracted[from] = reachable;
  }
  return contracted;
}
