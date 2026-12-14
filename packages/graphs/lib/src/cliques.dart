// Copyright (c) 2026, Joe Freeman
// Use of this source code is governed by an
// MIT-style license that can be found in the LICENSE file.
//
// Cliques: groups of nodes where every node is connected to every other.
// See https://en.wikipedia.org/wiki/Bron%E2%80%93Kerbosch_algorithm

/// Every maximal clique in an undirected graph.
///
/// A clique is maximal when no other node could be added to it. [neighbors]
/// must be symmetric: if `b` is a neighbor of `a` then `a` is a neighbor of
/// `b`. Neighbors that are not in [nodes] are ignored.
///
/// Uses Bron–Kerbosch with pivoting.
List<Set<T>> maximalCliques<T extends Object>(
  Iterable<T> nodes,
  Iterable<T> Function(T node) neighbors,
) {
  final nodeSet = nodes.toSet();
  if (nodeSet.isEmpty) return [];
  final adjacent = {
    for (final node in nodeSet)
      node: neighbors(node).where(nodeSet.contains).toSet()..remove(node),
  };
  final cliques = <Set<T>>[];

  void expand(Set<T> clique, Set<T> candidates, Set<T> excluded) {
    if (candidates.isEmpty) {
      if (excluded.isEmpty) cliques.add(clique);
      return;
    }
    // Pick the pivot with the most neighbors among the candidates, so the
    // fewest branches have to be explored.
    final pivot = candidates
        .followedBy(excluded)
        .reduce(
          (a, b) =>
              adjacent[a]!.intersection(candidates).length >=
                  adjacent[b]!.intersection(candidates).length
              ? a
              : b,
        );
    for (final node in candidates.difference(adjacent[pivot]!)) {
      expand(
        {...clique, node},
        candidates.intersection(adjacent[node]!),
        excluded.intersection(adjacent[node]!),
      );
      candidates.remove(node);
      excluded.add(node);
    }
  }

  expand(<T>{}, Set.of(nodeSet), <T>{});
  return cliques;
}

/// The largest clique in an undirected graph, or an empty set when there are
/// no nodes.
///
/// When several cliques share the largest size, which one is returned is not
/// defined. See [maximalCliques] for the rules [neighbors] must follow.
Set<T> maximumClique<T extends Object>(
  Iterable<T> nodes,
  Iterable<T> Function(T node) neighbors,
) {
  final cliques = maximalCliques(nodes, neighbors);
  if (cliques.isEmpty) return <T>{};
  return cliques.reduce((a, b) => b.length > a.length ? b : a);
}
