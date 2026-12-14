import 'package:campus_navigation/models/route_result.dart';
import 'package:campus_navigation/services/offline_campus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('offline map lists every campus location', () async {
    final locations = await OfflineCampus.instance.locations();
    expect(locations.length, 20);
    expect(locations.any((l) => l.id == 'R1_MAIN_GATE'), isTrue);
  });

  test('offline Dijkstra route matches the backend shape', () async {
    final route = await OfflineCampus.instance.route(
      sourceId: 'R1_MAIN_GATE',
      destinationId: 'LIBRARY',
      algorithm: RouteAlgorithm.dijkstra,
    );
    expect(route.source.id, 'R1_MAIN_GATE');
    expect(route.destination.id, 'LIBRARY');
    expect(route.waypoints.length, greaterThanOrEqualTo(2));
    expect(route.steps.last.pathType, 'ARRIVAL');
    expect(route.steps.last.instruction, contains('Library'));
    // Gate -> A Block 58 m + A Block -> Library 33 m
    expect(route.totalDistanceMeters, closeTo(91, 0.5));
  });

  test('offline BFS picks the path with fewer segments', () async {
    final bfs = await OfflineCampus.instance.route(
      sourceId: 'WORKSHOP',
      destinationId: 'CEMENTED_STAGE',
      algorithm: RouteAlgorithm.bfs,
    );
    final dijkstra = await OfflineCampus.instance.route(
      sourceId: 'WORKSHOP',
      destinationId: 'CEMENTED_STAGE',
      algorithm: RouteAlgorithm.dijkstra,
    );
    expect(bfs.segmentCount, lessThan(dijkstra.segmentCount));
  });
}
