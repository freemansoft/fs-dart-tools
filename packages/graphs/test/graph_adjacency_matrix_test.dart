import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

void main() {
  group('AdjacencyMatrix', () {
    // a -> b (1), b -> c (2), c <-> a (3)
    AdjacencyMatrix<String, int> build() => AdjacencyMatrix({
      MatrixEdgeDef(from: 'a', to: 'b', edgeData: 1),
      MatrixEdgeDef(from: 'b', to: 'c', edgeData: 2),
      MatrixEdgeDef(from: 'c', to: 'a', edgeData: 3, directed: false),
    });

    test('nodesNextTo follows edges forward only', () {
      final graph = build();
      expect(graph.nodesNextTo('a'), unorderedEquals(['b', 'c']));
      expect(graph.nodesNextTo('b'), ['c']);
      expect(graph.nodesNextTo('missing'), isEmpty);
    });

    test('nodesAdjacent follows edges both ways', () {
      final graph = build();
      expect(graph.nodesAdjacent('b'), unorderedEquals(['a', 'c']));
      expect(graph.nodesAdjacent('missing'), isEmpty);
    });

    test('edgesTo is directed and edgesBetween is not', () {
      final graph = build();
      expect(graph.edgesTo('a', 'b'), [1]);
      expect(graph.edgesTo('b', 'a'), isEmpty);
      expect(graph.edgesBetween('b', 'a'), [1]);
      expect(graph.edgesTo('a', 'missing'), isEmpty);
      expect(graph.edgesBetween('missing', 'a'), isEmpty);
    });

    test('an undirected edge is stored in both directions', () {
      final graph = build();
      expect(graph.edgesTo('a', 'c'), [3]);
      expect(graph.edgesTo('c', 'a'), [3]);
    });

    test('edgesBetween returns both directions when they differ', () {
      final graph = AdjacencyMatrix<String, int>({
        MatrixEdgeDef(from: 'a', to: 'b', edgeData: 1),
        MatrixEdgeDef(from: 'b', to: 'a', edgeData: 2),
      });
      expect(graph.edgesBetween('a', 'b'), unorderedEquals([1, 2]));
    });

    test('a definition without a target adds a node with no edges', () {
      final graph = AdjacencyMatrix<String, int>({
        MatrixEdgeDef(from: 'lonely'),
      });
      expect(graph.nodeMap.keys, ['lonely']);
      expect(graph.nodesAdjacent('lonely'), isEmpty);
    });

    test('mergeEdges keeps old edges and connects new nodes to old ones', () {
      final graph = build()
        ..mergeEdges({
          MatrixEdgeDef(from: 'c', to: 'd', edgeData: 4),
          MatrixEdgeDef(from: 'e', to: 'a', edgeData: 5),
        });
      expect(graph.edgesTo('a', 'b'), [1]);
      expect(graph.edgesTo('b', 'c'), [2]);
      expect(graph.edgesTo('c', 'a'), [3]);
      expect(graph.edgesTo('c', 'd'), [4]);
      expect(graph.edgesTo('e', 'a'), [5]);
      expect(graph.nodesNextTo('c'), unorderedEquals(['a', 'd']));
    });

    test('mergeEdges replaces the data of an existing edge', () {
      final graph = build()
        ..mergeEdges({MatrixEdgeDef(from: 'a', to: 'b', edgeData: 10)});
      expect(graph.edgesTo('a', 'b'), [10]);
    });

    test('rejects a target without data, or data without a target', () {
      expect(
        () => AdjacencyMatrix<String, int>({MatrixEdgeDef(from: 'a', to: 'b')}),
        throwsA(isA<InvalidMatrixEdgeDef<dynamic>>()),
      );
      expect(
        () => AdjacencyMatrix<String, int>({
          MatrixEdgeDef(from: 'a', edgeData: 1),
        }),
        throwsA(isA<InvalidMatrixEdgeDef<dynamic>>()),
      );
    });

    test('a rejected mergeEdges leaves the graph unchanged', () {
      final graph = build();
      expect(
        () => graph.mergeEdges({MatrixEdgeDef(from: 'x', to: 'y')}),
        throwsA(isA<InvalidMatrixEdgeDef<dynamic>>()),
      );
      expect(graph.nodeMap.keys, unorderedEquals(['a', 'b', 'c']));
      expect(graph.nodesNextTo('a'), unorderedEquals(['b', 'c']));
    });

    test('works as the edges function for a search', () {
      final result = breadthFirstSearch(['b'], build().nodesNextTo);
      expect(result.pathTo('a'), ['b', 'c', 'a']);
    });
  });
}
