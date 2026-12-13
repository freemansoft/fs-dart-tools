## 2.0.0

- **Breaking:** require Dart 3.14 (bundled with Flutter 3.50.3).
- Update all dependencies to their latest versions, including
  `very_good_analysis` 11.
- Declare constructors with the Dart 3.14 `new` syntax, as the
  `unnecessary_type_name_in_constructor` lint now asks.
- **Breaking:** `package:graphs` is now only a dev dependency, used by the
  examples. Nothing in the library imports it, so add it to your own
  `pubspec.yaml` if you use its algorithms.
- Fix `AdjacencyMatrix.mergeEdges` crashing with a `RangeError` when new
  nodes are merged together with nodes already in the graph.
- Fix `AdjacencyMatrix` keeping the nodes of a rejected `MatrixEdgeDef`,
  which left the graph unusable. Definitions are now checked first.
- Fix `UndirectedGraphEdgeList.edgesBetween` missing an edge when its ends
  are given in the opposite order to how it was stored.
- Fix `PathSearchResult.allPathsTo` recursing forever when zero cost edges
  form a loop. It now returns only paths that visit no node twice.

## 1.1.0

- Add `breadthFirstSearch`, `dijkstra` and `aStar`, which return a
  `PathSearchResult` that keeps every equally cheap route.
- Add `longestSimplePath` and `contractGraph`.
- Add `maximalCliques` and `maximumClique`.
- Require Dart 3.12 and update all dependencies to their latest versions.
- Fix analyzer warnings raised by the newer `very_good_analysis`.
- **Breaking:** the library is now imported as
  `package:fs_graphs/fs_graphs.dart` instead of `package:fs_graphs/graphs.dart`,
  following the convention of naming the main file after the package.
- Fix `mergeEdges` on both edge lists so a new edge replaces the data of an
  equal edge already in the graph, as documented. It used to keep the old one.
- Document every public class, constructor and field, and turn on the
  `public_member_api_docs` lint so new ones must be documented.

## 1.0.0

- Initial version.
