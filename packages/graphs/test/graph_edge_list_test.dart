import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

void main() {
  const a = GraphNode<int>(id: 'a');
  const b = GraphNode<int>(id: 'b');
  const c = GraphNode<int>(id: 'c');
  const missing = GraphNode<int>(id: 'missing');

  group('DirectedGraphEdgeList', () {
    // a -> b (1), a -> c (2), b -> a (3)
    DirectedGraphEdgeList<int, int> build() => DirectedGraphEdgeList({
      DirectedGraphEdge(from: a, to: b, data: 1),
      DirectedGraphEdge(from: a, to: c, data: 2),
      DirectedGraphEdge(from: b, to: a, data: 3),
    });

    test('nodesNextTo and edgesNextTo follow edges forward only', () {
      final graph = build();
      expect(graph.nodesNextTo(a), unorderedEquals([b, c]));
      expect(graph.nodesNextTo(c), isEmpty);
      expect(graph.edgesNextTo(a).map((e) => e.data), unorderedEquals([1, 2]));
      expect(graph.edgesNextTo(missing), isEmpty);
    });

    test('edgesTo returns only edges in that direction', () {
      final graph = build();
      expect(graph.edgesTo(a, b).map((e) => e.data), [1]);
      expect(graph.edgesTo(b, a).map((e) => e.data), [3]);
      expect(graph.edgesTo(c, a), isEmpty);
    });

    test('keeps edges between the same nodes with different data types', () {
      final graph = DirectedGraphEdgeList<int, Object>({
        DirectedGraphEdge<int, String>(from: a, to: b, data: 'x'),
        DirectedGraphEdge<int, int>(from: a, to: b, data: 5),
      });
      expect(graph.edgesTo(a, b), hasLength(2));
      expect(graph.nodesNextTo(a), [b]);
    });

    test('mergeEdges adds new edges and replaces existing data', () {
      final graph = build()
        ..mergeEdges({
          DirectedGraphEdge(from: a, to: b, data: 10),
          DirectedGraphEdge(from: c, to: b, data: 4),
        });
      expect(graph.edges, hasLength(4));
      expect(graph.edgesTo(a, b).single.data, 10);
      expect(graph.nodesNextTo(c), [b]);
    });
  });

  group('UndirectedGraphEdgeList', () {
    // a - b (1), a - c (2)
    UndirectedGraphEdgeList<int, int> build() => UndirectedGraphEdgeList({
      UndirectedGraphEdge(from: a, to: b, data: 1),
      UndirectedGraphEdge(from: c, to: a, data: 2),
    });

    test('an edge given twice in opposite directions is stored once', () {
      final graph = UndirectedGraphEdgeList<int, int>({
        UndirectedGraphEdge(from: a, to: b, data: 1),
        UndirectedGraphEdge(from: b, to: a, data: 1),
      });
      expect(graph.edges, hasLength(1));
    });

    test('nodesAdjacent and edgesAdjacent see edges from either end', () {
      final graph = build();
      expect(graph.nodesAdjacent(a), unorderedEquals([b, c]));
      expect(graph.nodesAdjacent(b), [a]);
      expect(
        graph.edgesAdjacent(a).map((e) => e.data),
        unorderedEquals([1, 2]),
      );
      expect(graph.nodesAdjacent(missing), isEmpty);
    });

    test('edgesBetween finds an edge whichever end is given first', () {
      final graph = build();
      expect(graph.edgesBetween(a, b).map((e) => e.data), [1]);
      expect(graph.edgesBetween(b, a).map((e) => e.data), [1]);
      expect(graph.edgesBetween(b, c), isEmpty);
    });

    test('mergeEdges replaces the data of an edge given in reverse', () {
      final graph = build()
        ..mergeEdges({UndirectedGraphEdge(from: b, to: a, data: 10)});
      expect(graph.edges, hasLength(2));
      expect(graph.edgesBetween(a, b).single.data, 10);
    });

    test('works as the edges function for a search', () {
      final result = breadthFirstSearch([b], build().nodesAdjacent);
      expect(result.pathTo(c), [b, a, c]);
    });
  });
}
