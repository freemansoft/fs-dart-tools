// Copyright (c) 2026, Joe Freeman
// Use of this source code is governed by an
// MIT-style license that can be found in the LICENSE file.
//
// Single source (or multi source) shortest path searches over implicit
// graphs. A graph is described only by an `edges` function, the same style
// used by https://pub.dev/packages/graphs, so a grid, a state machine or one
// of the graph representations in this package can be searched without
// converting it first.

import 'dart:collection';

import 'package:collection/collection.dart';

/// Returns the `(neighbor, cost)` pairs reachable in one step from a node.
///
/// Costs must be zero or greater.
typedef WeightedEdges<T> = Iterable<(T, int)> Function(T node);

/// The outcome of [breadthFirstSearch], [dijkstra] or [aStar].
///
/// Every shortest path is kept, not just one. When several routes reach a
/// node at the same cost, all of their previous nodes are remembered in
/// [predecessorsOf]. That supports questions like "how many tiles are on any
/// best path" without running the search again.
class PathSearchResult<T extends Object> {
  new _(
    this.starts,
    this._settled,
    this._predecessors,
    this.goals,
  );

  /// The nodes the search started from. Each has distance 0.
  final Set<T> starts;

  /// The goal nodes reached at the lowest cost.
  ///
  /// Empty when no `isGoal` was given or no goal was reachable. Holds more
  /// than one node when several goals tie, for example the same grid square
  /// reached while facing different directions.
  final Set<T> goals;

  final Map<T, int> _settled;
  final Map<T, Set<T>> _predecessors;

  /// Final shortest distance to every node the search finished with.
  ///
  /// When the search stopped early at a goal this only covers nodes no
  /// farther than the goal.
  Map<T, int> get distances => UnmodifiableMapView(_settled);

  /// The cost of reaching [goals], or `null` when no goal was reached.
  int? get goalDistance => goals.isEmpty ? null : _settled[goals.first];

  /// One cheapest path from a start to the first of [goals], or `null`.
  List<T>? get path => goals.isEmpty ? null : pathTo(goals.first);

  /// Shortest distance to [node], or `null` if it was not reached.
  int? distanceTo(T node) => _settled[node];

  /// Whether the search found a shortest distance for [node].
  bool reached(T node) => _settled.containsKey(node);

  /// Every node that comes directly before [node] on some shortest path.
  Set<T> predecessorsOf(T node) =>
      UnmodifiableSetView(_predecessors[node] ?? <T>{});

  /// One cheapest path from a start node to [target], including both ends.
  ///
  /// Returns `null` when [target] was not reached.
  List<T>? pathTo(T target) {
    if (!reached(target)) return null;
    final reversed = <T>[target];
    var current = target;
    while (!starts.contains(current)) {
      current = _predecessors[current]!.first;
      reversed.add(current);
    }
    return reversed.reversed.toList();
  }

  /// Every cheapest path from a start node to [target] that visits no node
  /// twice.
  ///
  /// Edges that cost 0 can form loops that keep the cost the same; those
  /// loops are never followed. The number of paths can grow exponentially,
  /// so prefer [nodesOnShortestPaths] when only the set of nodes matters.
  Iterable<List<T>> allPathsTo(T target) => _simplePathsTo(target, {target});

  Iterable<List<T>> _simplePathsTo(T target, Set<T> onPath) sync* {
    if (!reached(target)) return;
    if (starts.contains(target)) {
      yield [target];
      return;
    }
    for (final previous in _predecessors[target] ?? <T>{}) {
      if (onPath.contains(previous)) continue;
      for (final path in _simplePathsTo(previous, {...onPath, previous})) {
        yield [...path, target];
      }
    }
  }

  /// Every node lying on at least one cheapest path to any of [targets].
  ///
  /// Defaults to [goals] when [targets] is not given.
  Set<T> nodesOnShortestPaths([Iterable<T>? targets]) {
    final pending = ListQueue<T>.of((targets ?? goals).where(reached));
    final seen = pending.toSet();
    while (pending.isNotEmpty) {
      for (final previous in _predecessors[pending.removeFirst()] ?? <T>{}) {
        if (seen.add(previous)) pending.add(previous);
      }
    }
    return seen;
  }
}

/// Breadth first search where every edge costs 1.
///
/// * [starts] one or more nodes at distance 0.
/// * [edges] returns the neighbors of a node.
/// * [isGoal] when given, the search stops once every goal at the lowest
///   distance has been found. Otherwise it explores everything reachable.
/// * [maxDistance] when given, nodes farther than this are not explored.
///   Useful for "which squares can be reached in exactly 64 steps" puzzles.
PathSearchResult<T> breadthFirstSearch<T extends Object>(
  Iterable<T> starts,
  Iterable<T> Function(T node) edges, {
  bool Function(T node)? isGoal,
  int? maxDistance,
}) {
  final startSet = starts.toSet();
  final distances = {for (final start in startSet) start: 0};
  final predecessors = <T, Set<T>>{};
  final goals = <T>{};
  int? goalDistance;
  final queue = ListQueue<T>.of(startSet);

  while (queue.isNotEmpty) {
    final node = queue.removeFirst();
    final distance = distances[node]!;
    if (goalDistance != null && distance > goalDistance) break;
    if (isGoal != null && isGoal(node)) {
      goalDistance = distance;
      goals.add(node);
      continue;
    }
    if (goalDistance != null) continue;
    if (maxDistance != null && distance >= maxDistance) continue;

    final nextDistance = distance + 1;
    for (final neighbor in edges(node)) {
      final known = distances[neighbor];
      if (known == null) {
        distances[neighbor] = nextDistance;
        predecessors[neighbor] = {node};
        queue.add(neighbor);
      } else if (known == nextDistance) {
        predecessors[neighbor]!.add(node);
      }
    }
  }

  // Nodes still waiting in the queue were reached but never expanded. Their
  // distances are still correct for breadth first search, but leaving them
  // out keeps the meaning of `distances` the same as for dijkstra.
  if (goalDistance != null) {
    distances.removeWhere((_, distance) => distance > goalDistance!);
  }

  return PathSearchResult._(startSet, distances, predecessors, goals);
}

/// Dijkstra's lowest cost search for graphs with weighted edges.
///
/// * [starts] one or more nodes at cost 0.
/// * [edges] returns `(neighbor, cost)` pairs. Costs must not be negative.
/// * [isGoal] when given, the search stops once every goal at the lowest
///   cost has been found. Otherwise it explores everything reachable.
/// * [maxDistance] when given, nodes costing more than this are not explored.
///
/// Nodes are usually search states rather than places. For a reindeer that
/// pays to turn, a node would be `(position, facing)`.
PathSearchResult<T> dijkstra<T extends Object>(
  Iterable<T> starts,
  WeightedEdges<T> edges, {
  bool Function(T node)? isGoal,
  int? maxDistance,
}) =>
    aStar(
      starts,
      edges,
      heuristic: (_) => 0,
      isGoal: isGoal,
      maxDistance: maxDistance,
    );

/// A* search: Dijkstra guided by an estimate of the remaining cost.
///
/// [heuristic] must never overestimate the remaining cost to a goal, and
/// must be consistent: for every edge `a -> b` with cost `c`,
/// `heuristic(a) <= c + heuristic(b)`. Manhattan distance on a grid where
/// each step costs at least 1 meets both rules. With a heuristic that breaks
/// them the cost found may not be the lowest.
///
/// The other arguments behave as in [dijkstra].
PathSearchResult<T> aStar<T extends Object>(
  Iterable<T> starts,
  WeightedEdges<T> edges, {
  required int Function(T node) heuristic,
  bool Function(T node)? isGoal,
  int? maxDistance,
}) {
  final startSet = starts.toSet();
  final best = <T, int>{};
  final settled = <T, int>{};
  final predecessors = <T, Set<T>>{};
  final goals = <T>{};
  int? goalDistance;

  // Each entry is (estimated total cost, cost so far, node). Entries are
  // never removed when a cheaper route is found; stale ones are skipped.
  final queue = HeapPriorityQueue<(int, int, T)>(
    (a, b) => a.$1.compareTo(b.$1),
  );
  for (final start in startSet) {
    best[start] = 0;
    queue.add((heuristic(start), 0, start));
  }

  while (queue.isNotEmpty) {
    final (estimate, distance, node) = queue.removeFirst();
    // Keep going after the first goal until nothing left could tie it, so
    // that every equally cheap goal and route is recorded.
    if (goalDistance != null && estimate > goalDistance) break;
    if (settled.containsKey(node) || distance > best[node]!) continue;
    settled[node] = distance;

    if (isGoal != null && isGoal(node)) {
      goalDistance ??= distance;
      goals.add(node);
      continue;
    }
    if (maxDistance != null && distance >= maxDistance) continue;

    for (final (neighbor, cost) in edges(node)) {
      if (cost < 0) {
        throw ArgumentError.value(
          cost,
          'cost',
          'Edge from $node to $neighbor has a negative cost',
        );
      }
      final nextDistance = distance + cost;
      if (maxDistance != null && nextDistance > maxDistance) continue;
      final known = best[neighbor];
      if (known == null || nextDistance < known) {
        best[neighbor] = nextDistance;
        predecessors[neighbor] = {node};
        queue.add((nextDistance + heuristic(neighbor), nextDistance, neighbor));
      } else if (nextDistance == known) {
        // A start node reached again at cost 0 has no entry yet.
        (predecessors[neighbor] ??= {}).add(node);
      }
    }
  }

  return PathSearchResult._(startSet, settled, predecessors, goals);
}
