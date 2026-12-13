# Graph implementations

Graphs implemented in a way that works for <https://pub.dev/packages/graphs> hosted on [dart-lang-tools on GitHub](https://github.com/dart-lang/tools/tree/main/pkgs/graphs)

## Usage

Add the package from git, pinned to a commit:

```yaml
dependencies:
  fs_graphs:
    git:
      url: https://github.com/freemansoft/fs-dart-tools.git
      path: packages/graphs
      ref: <commit-sha>
```

Then import everything from the package's barrel file:

```dart
import 'package:fs_graphs/fs_graphs.dart';
```

## Graph Types

...for some definition of "implemented"

* [Adjacency Matrix](https://en.wikipedia.org/wiki/Adjacency_matrix)
* [Adjacency List](https://en.wikipedia.org/wiki/Adjacency_list)
* [Edge List](https://en.wikipedia.org/wiki/Edge_list)

### Possible future graph types

* [Incidence Matrix](https://en.wikipedia.org/wiki/Incidence_matrix)

## Graph Implementations

This currently implements weak sauce versions of the following models. All of the implementations support generics so that you can use your own `Node` and `Edge` implementations.

Simple `Node<T>`  and `Edge<N>` are provided.  They let you put data on your node or edge.  The latter is useful if you wanted something like weights on edges.

| Implementation   | Class                      | Directed _edges_ | Undirected _edges_ | Multiple _edges_[1] | Edge data[2] | Notes                                                                                        |
| ---------------- | -------------------------- | ---------------- | ------------------ | ------------------- | ------------ | -------------------------------------------------------------------------------------------- |
| Adjacency List   | DirectedGraphAdjacencyList | Yes              | Slow               | Yes [3]             | No           | This is a denormalized directed graph representation _by design_.                            |
| Adjacency Matrix | AdjacencyMatrix            | Yes              | Yes                | No                  | Yes [5]      | This is a matrix graph representation.  Edges can be added as directed or undirected.        |
| Edge List        | DirectedGraphEdgeList      | Yes              | Slow               | Yes [4]             | Yes [5]      | This is a normalized graph representation.                                                   |
| Edge List        | UndirectionalGraphEdgeList | Yes              | Yes                | Yes [4]             | Yes [5]      | This is a normalized graph representation where all the edges are treated as bi-directional. |

Notes

1. Multiple edges means multiple edges are supported between two nodes
1. Data can be stored on the edge itself
1. Reverse direction only.
1. Must be of different generic types.  `DirectedGraphEdge<Owner>` and `DirectedGraphEdge<Renter>`.  These still support your custom node types or arbitratrary edge data.
1. Edges data can be of different types

### Directional Edges

Some of the graph storage implementations lend themselves to directed graphs. They support reverse or nondirected edges functions in inefficient manners.  Some of this can be overcome by adding two edges, one in each direction.

Some of the graph storage implementations are hard wired to be _undirected_.  They don't actually support one way _directed_ graphs.

### Example Graph

The example graph has **two** node types, _Person_ and _Property_ and two relation types, one _person-to-person_ and one _person-to-property_.

None of the graph implementations implement Node/Relationship restrictions.

![Example graph used in following in following representations.](images/Example-Graph.drawio.png)

#### Edge List

Graph nodes are defined with their properties.  Then each relationship is defined via an edge that contains the source, target and any edge data including an edge type.  There is a row for each outbound relationship, in directed graphs.

This chart shows properties as edge list entries but that isn't required.

![Example graph stored in an edge list](images/Graph-Edge-List.drawio.png)

#### Adjacency List

All of the graph nodes are defined.  Each graph node has a list of outbound edges. Those edges can contain data.

Adjacency List does not retain any relationship _type_ though that could be a property on the relationship if it supports data.

![Example graph stored in an adjacency list](images/Graph-Adjacency-List.drawio.png)

#### Adjacency Matrix

Relationships with type and possible metadata are stored in a table.  The table can be sparse depending on the number of relatinships.

![Example graph stored in an adjacency matrix](images/Graph-Adjacency-Matrix.drawio.png)

#### Video

A video walkthrough  [![Discussion of the graph implementations](https://img.youtube.com/vi/caaIZ3dpLxw/0.jpg)](https://www.youtube.com/watch?v=caaIZ3dpLxw)

## Algorithms

Like [package:graphs](https://pub.dev/packages/graphs), these take an `edges` function instead of a graph object. Anything that can list a node's neighbors can be searched: a grid, a puzzle state, or one of the graph types above. Use `package:graphs` itself for `topologicalSort`, `stronglyConnectedComponents` and `transitiveClosure`; `fs_graphs` does not depend on it, so add it to your own `pubspec.yaml`.

| Function               | Use it for                                                         |
| ---------------------- | ------------------------------------------------------------------ |
| `breadthFirstSearch`   | Fewest steps when every move costs the same                        |
| `dijkstra`             | Lowest total cost when moves cost different amounts                |
| `aStar`                | Dijkstra guided by an estimate of the cost remaining               |
| `longestSimplePath`    | Most expensive route that never revisits a node (brute force)      |
| `contractGraph`        | Collapsing corridors into weighted edges before a longest path run |
| `maximalCliques`       | Every group where all members connect to each other                |
| `maximumClique`        | The largest such group                                             |
| `minimumCut`           | Cheapest set of weighted edges whose removal splits the graph      |
| `minimumCutUnweighted` | Fewest edges whose removal splits the graph in two                 |

Weighted searches use `(neighbor, cost)` records for edges. Costs are `int` and must not be negative.

`breadthFirstSearch`, `dijkstra` and `aStar` return a `PathSearchResult`. It keeps every equally cheap route, so these all come from one search:

* `distanceTo(node)` and `distances` for every finished node
* `pathTo(node)` for one cheapest path, or `allPathsTo(node)` for all of them
* `goals`, every goal tied for the lowest cost when an `isGoal` was given
* `nodesOnShortestPaths()` for every node on any cheapest path to those goals

Search nodes are often states rather than places. This finds the cheapest route through a maze where turning costs 1000 and stepping forward costs 1:

```dart
typedef State = (int row, int col, int facing);
const directions = [(-1, 0), (0, 1), (1, 0), (0, -1)];

final result = dijkstra<State>(
  [(startRow, startCol, 1)],
  (s) sync* {
    final (row, col, facing) = s;
    final (dr, dc) = directions[facing];
    if (open.contains((row + dr, col + dc))) {
      yield ((row + dr, col + dc, facing), 1);
    }
    yield ((row, col, (facing + 1) % 4), 1000);
    yield ((row, col, (facing + 3) % 4), 1000);
  },
  isGoal: (s) => (s.$1, s.$2) == end,
);
print(result.goalDistance);
print(result.nodesOnShortestPaths().map((s) => (s.$1, s.$2)).toSet().length);
```

## Additional information

### General graph references

* [Graph discrete mathematics](https://en.wikipedia.org/wiki/Graph_(discrete_mathematics))
* [Directed Graphs](https://en.wikipedia.org/wiki/Directed_graph)

### Dart references on algorithms

* [Data Structures and Algorithms 5/5 by Al-Shahmeh](https://medium.com/@m.m.shahmeh/data-structures-algorithms-in-dart-5-5-660e0ef30a4d)
