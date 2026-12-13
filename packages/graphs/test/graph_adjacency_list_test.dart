import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

void main() {
  group('DirectedGraphAdjacencyList', () {
    // a -> c, b -> c, c -> a, c -> d
    DirectedGraphAdjacencyList<String> build() => DirectedGraphAdjacencyList({
      'a': {'c'},
      'b': {'c'},
      'c': {'a', 'd'},
    });

    test('nodesNextTo follows edges forward only', () {
      final graph = build();
      expect(graph.nodesNextTo('c'), unorderedEquals(['a', 'd']));
      expect(graph.nodesNextTo('d'), isEmpty);
      expect(graph.nodesNextTo('missing'), isEmpty);
    });

    test('nodesAdjacent follows edges both ways', () {
      final graph = build();
      expect(graph.nodesAdjacent('c'), unorderedEquals(['a', 'b', 'd']));
      expect(graph.nodesAdjacent('d'), ['c']);
      expect(graph.nodesAdjacent('missing'), isEmpty);
    });

    test("mergeEdges adds new nodes and replaces a node's edges", () {
      final graph = build()
        ..mergeEdges({
          'z': {'d'},
          'c': {'b'},
        });
      expect(graph.nodesNextTo('z'), ['d']);
      expect(graph.nodesNextTo('c'), ['b']);
      expect(graph.nodesAdjacent('d'), ['z']);
    });

    test('later changes to the source map do not change the graph', () {
      final source = {
        'a': {'b'},
      };
      final graph = DirectedGraphAdjacencyList(source);
      source['x'] = {'a'};
      expect(graph.nodesAdjacent('a'), ['b']);
    });

    test('works as the edges function for a search', () {
      final result = breadthFirstSearch(['b'], build().nodesNextTo);
      expect(result.pathTo('d'), ['b', 'c', 'd']);
    });
  });
}
