import 'campus_location.dart';

/// Route strategy: shortest distance (Dijkstra) or fewest segments (BFS).
enum RouteAlgorithm {
  dijkstra('DIJKSTRA', 'Shortest Distance'),
  bfs('BFS', 'Fewest Turns');

  const RouteAlgorithm(this.wireName, this.label);

  final String wireName;
  final String label;
}

/// One human-readable walking instruction from the backend.
class RouteStep {
  const RouteStep({
    required this.stepNumber,
    required this.fromId,
    required this.toId,
    required this.instruction,
    required this.distanceMeters,
    required this.cumulativeDistanceMeters,
    required this.pathType,
    required this.accessible,
  });

  final int stepNumber;
  final String fromId;
  final String toId;
  final String instruction;
  final double distanceMeters;
  final double cumulativeDistanceMeters;
  final String pathType;
  final bool accessible;

  bool get isArrival => pathType == 'ARRIVAL';

  String get pathTypeLabel {
    switch (pathType) {
      case 'MAIN_ROAD':
        return 'Main road';
      case 'PEDESTRIAN_PATH':
        return 'Pedestrian path';
      case 'GARDEN_PATH':
        return 'Garden walking path';
      case 'SERVICE_ROAD':
        return 'Service road';
      default:
        return 'Campus path';
    }
  }

  factory RouteStep.fromJson(Map<String, dynamic> json) => RouteStep(
        stepNumber: (json['stepNumber'] as num?)?.toInt() ?? 0,
        fromId: json['fromId'] as String? ?? '',
        toId: json['toId'] as String? ?? '',
        instruction: json['instruction'] as String? ?? '',
        distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0,
        cumulativeDistanceMeters:
            (json['cumulativeDistanceMeters'] as num?)?.toDouble() ?? 0,
        pathType: json['pathType'] as String? ?? 'PEDESTRIAN_PATH',
        accessible: json['accessible'] as bool? ?? true,
      );
}

/// Full response of `GET /api/v1/route`.
class RouteResult {
  const RouteResult({
    required this.algorithm,
    required this.source,
    required this.destination,
    required this.totalDistanceMeters,
    required this.segmentCount,
    required this.estimatedWalkMinutes,
    required this.waypoints,
    required this.steps,
  });

  final String algorithm;
  final CampusLocation source;
  final CampusLocation destination;
  final double totalDistanceMeters;
  final int segmentCount;
  final double estimatedWalkMinutes;
  final List<CampusLocation> waypoints;
  final List<RouteStep> steps;

  factory RouteResult.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(dynamic value, T Function(Map<String, dynamic>) parse) {
      if (value is! List) return <T>[];
      return value
          .whereType<Map<String, dynamic>>()
          .map(parse)
          .toList(growable: false);
    }

    return RouteResult(
      algorithm: json['algorithm'] as String? ?? 'DIJKSTRA',
      source: CampusLocation.fromJson(json['source'] as Map<String, dynamic>),
      destination: CampusLocation.fromJson(
          json['destination'] as Map<String, dynamic>),
      totalDistanceMeters:
          (json['totalDistanceMeters'] as num?)?.toDouble() ?? 0,
      segmentCount: (json['segmentCount'] as num?)?.toInt() ?? 0,
      estimatedWalkMinutes:
          (json['estimatedWalkMinutes'] as num?)?.toDouble() ?? 0,
      waypoints: parseList(json['waypoints'], CampusLocation.fromJson),
      steps: parseList(json['steps'], RouteStep.fromJson),
    );
  }

  /// Payload for `window.renderRoute(waypointsJson)`: only x/y/z and the name.
  List<Map<String, dynamic>> get waypointPayload => waypoints
      .map((w) => {
            'id': w.id,
            'name': w.name,
            'x': w.x,
            'y': w.y,
            'z': w.z,
          })
      .toList(growable: false);

  String get distanceLabel => totalDistanceMeters >= 1000
      ? '${(totalDistanceMeters / 1000).toStringAsFixed(2)} km'
      : '${totalDistanceMeters.round()} m';

  String get timeLabel {
    if (estimatedWalkMinutes < 1) {
      return '< 1 min';
    }
    return '${estimatedWalkMinutes.round()} min';
  }
}
