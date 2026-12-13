import 'package:fs_graphs/fs_graphs.dart';
import 'package:test/test.dart';

void main() {
  const a = GraphNode(id: 'a', data: 1);
  const b = GraphNode(id: 'b', data: 2);

  group('GraphNode', () {
    test('is identified by id alone', () {
      const sameIdOtherData = GraphNode(id: 'a', data: 99);
      expect(sameIdOtherData, a);
      expect(sameIdOtherData.hashCode, a.hashCode);
      expect(a, isNot(b));
    });
  });

  group('DirectedGraphEdge', () {
    test('equality ignores data but respects direction', () {
      final ab = DirectedGraphEdge(from: a, to: b, data: 'x');
      final abOtherData = DirectedGraphEdge(from: a, to: b, data: 'y');
      final ba = DirectedGraphEdge(from: b, to: a, data: 'x');
      expect(abOtherData, ab);
      expect(abOtherData.hashCode, ab.hashCode);
      expect(ba, isNot(ab));
    });

    test('edges with different data types are different edges', () {
      expect(
        DirectedGraphEdge<int, String>(from: a, to: b),
        isNot(DirectedGraphEdge<int, int>(from: a, to: b)),
      );
    });

    test('is never equal to an undirected edge', () {
      expect(
        DirectedGraphEdge<int, int>(from: a, to: b),
        isNot(UndirectedGraphEdge<int, int>(from: a, to: b)),
      );
    });
  });

  group('UndirectedGraphEdge', () {
    test('equality and hashCode ignore direction and data', () {
      final ab = UndirectedGraphEdge(from: a, to: b, data: 'x');
      final ba = UndirectedGraphEdge(from: b, to: a, data: 'y');
      expect(ba, ab);
      expect(ba.hashCode, ab.hashCode);
      expect({ab, ba}, hasLength(1));
    });
  });
}
