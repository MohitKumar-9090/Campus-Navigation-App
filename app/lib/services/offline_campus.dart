import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

import '../models/campus_location.dart';
import '../models/route_result.dart';

/// Offline copy of the campus map.
///
/// The asset [campusDataAsset] mirrors the seed data of the Spring Boot
/// backend, so the app can list locations and calculate routes without a
/// network connection. The routing code below repeats the server algorithm
/// (Dijkstra for shortest distance, BFS for fewest segments) and writes the
/// same instruction text, so both modes look identical in the UI.
class OfflineCampus {
  OfflineCampus._();

  static final OfflineCampus instance = OfflineCampus._();

  static const String campusDataAsset = 'assets/data/campus_offline.json';

  List<CampusLocation>? _locations;
  Map<String, CampusLocation> _byId = const <String, CampusLocation>{};
  Map<String, List<OfflineEdge>> _adjacency = const <String, List<OfflineEdge>>{};
  Future<void>? _loading;

  bool get isLoaded => _locations != null;

  /// Loads the bundled campus data once and keeps it in memory.
  Future<void> ensureLoaded() {
    return _loading ??= _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle.loadString(campusDataAsset);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final locations = (json['locations'] as List<dynamic>? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(CampusLocation.fromJson)
        .toList(growable: false);
    final edges = (json['edges'] as List<dynamic>? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(OfflineEdge.fromJson)
        .toList(growable: false);

    final byId = <String, CampusLocation>{for (final l in locations) l.id: l};
    final adjacency = <String, List<OfflineEdge>>{};
    for (final edge in edges) {
      adjacency.putIfAbsent(edge.from, () => <OfflineEdge>[]).add(edge);
      adjacency
          .putIfAbsent(edge.to, () => <OfflineEdge>[])
          .add(edge.reversed());
    }

    _locations = locations;
    _byId = byId;
    _adjacency = adjacency;
  }

  Future<List<CampusLocation>> locations() async {
    await ensureLoaded();
    return _locations ?? const <CampusLocation>[];
  }

  /// Local route between two location ids.
  ///
  /// Throws [OfflineRouteException] when the ids are unknown or no walkable
  /// path exists.
  Future<RouteResult> route({
    required String sourceId,
    required String destinationId,
    required RouteAlgorithm algorithm,
  }) async {
    await ensureLoaded();
    final source = _byId[sourceId];
    final destination = _byId[destinationId];
    if (source == null || destination == null) {
      throw const OfflineRouteException('This place is not in the offline map.');
    }
    if (sourceId == destinationId) {
      throw const OfflineRouteException('Start and destination are the same.');
    }

    final path = algorithm == RouteAlgorithm.bfs
        ? _breadthFirstPath(sourceId, destinationId)
        : _shortestPath(sourceId, destinationId);
    if (path == null) {
      throw OfflineRouteException(
        'No walkable path exists between ${source.name} and ${destination.name}.',
      );
    }

    final waypoints = <CampusLocation>[_byId[path.nodeIds.first]!];
    final steps = <RouteStep>[];
    double cumulative = 0;
    for (var i = 0; i < path.edges.length; i++) {
      final edge = path.edges[i];
      final from = _byId[path.nodeIds[i]]!;
      final to = _byId[path.nodeIds[i + 1]]!;
      waypoints.add(to);
      cumulative += edge.distanceMeters;
      steps.add(RouteStep(
        stepNumber: i + 1,
        fromId: from.id,
        toId: to.id,
        instruction: 'Walk ${edge.distanceMeters.round()} m '
            '${_compass(from, to)} along the ${_pathLabel(edge.pathType)} '
            'to ${to.name}.',
        distanceMeters: edge.distanceMeters,
        cumulativeDistanceMeters: _round1(cumulative),
        pathType: edge.pathType,
        accessible: edge.accessible,
      ));
    }
    steps.add(RouteStep(
      stepNumber: steps.length + 1,
      fromId: destination.id,
      toId: destination.id,
      instruction: 'Arrive at ${destination.name}.',
      distanceMeters: 0,
      cumulativeDistanceMeters: _round1(cumulative),
      pathType: 'ARRIVAL',
      accessible: true,
    ));

    final minutes =
        _round1(cumulative / 1.3 / 60.0);
    return RouteResult(
      algorithm: algorithm.wireName,
      source: source,
      destination: destination,
      totalDistanceMeters: _round1(cumulative),
      segmentCount: path.edges.length,
      estimatedWalkMinutes: minutes,
      waypoints: waypoints,
      steps: steps,
    );
  }

  // ------------------------------------------------------------ graph search

  _Path? _shortestPath(String sourceId, String destinationId) {
    final distance = <String, double>{for (final id in _byId.keys) id: double.infinity};
    final parent = <String, String>{};
    final parentEdge = <String, OfflineEdge>{};
    final settled = <String>{};
    distance[sourceId] = 0;

    while (settled.length < _byId.length) {
      String? current;
      var best = double.infinity;
      for (final entry in distance.entries) {
        if (!settled.contains(entry.key) && entry.value < best) {
          best = entry.value;
          current = entry.key;
        }
      }
      if (current == null || current == destinationId) {
        break;
      }
      settled.add(current);
      for (final edge in _adjacency[current] ?? const <OfflineEdge>[]) {
        if (settled.contains(edge.to)) {
          continue;
        }
        final candidate = best + edge.distanceMeters;
        if (candidate < (distance[edge.to] ?? double.infinity)) {
          distance[edge.to] = candidate;
          parent[edge.to] = current;
          parentEdge[edge.to] = edge;
        }
      }
    }

    if (!distance.containsKey(destinationId) ||
        distance[destinationId] == double.infinity) {
      return null;
    }
    return _rebuild(sourceId, destinationId, parent, parentEdge);
  }

  _Path? _breadthFirstPath(String sourceId, String destinationId) {
    final parent = <String, String>{};
    final parentEdge = <String, OfflineEdge>{};
    final visited = <String>{sourceId};
    final queue = <String>[sourceId];

    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      if (current == destinationId) {
        break;
      }
      for (final edge in _adjacency[current] ?? const <OfflineEdge>[]) {
        if (!visited.add(edge.to)) {
          continue;
        }
        parent[edge.to] = current;
        parentEdge[edge.to] = edge;
        queue.add(edge.to);
      }
    }

    if (!visited.contains(destinationId)) {
      return null;
    }
    return _rebuild(sourceId, destinationId, parent, parentEdge);
  }

  _Path? _rebuild(
    String sourceId,
    String destinationId,
    Map<String, String> parent,
    Map<String, OfflineEdge> parentEdge,
  ) {
    final nodeIds = <String>[destinationId];
    final edges = <OfflineEdge>[];
    var cursor = destinationId;
    while (cursor != sourceId) {
      final edge = parentEdge[cursor];
      final parentId = parent[cursor];
      if (edge == null || parentId == null) {
        return null;
      }
      edges.add(edge);
      nodeIds.add(parentId);
      cursor = parentId;
    }
    return _Path(nodeIds.reversed.toList(growable: false),
        edges.reversed.toList(growable: false));
  }

  // ------------------------------------------------------------- formatting

  static String _compass(CampusLocation from, CampusLocation to) {
    final east = to.x - from.x;
    final north = to.z - from.z;
    if (east.abs() < 0.001 && north.abs() < 0.001) {
      return 'straight ahead';
    }
    var degrees = math.atan2(east, north) * 180 / math.pi;
    if (degrees < 0) {
      degrees += 360;
    }
    const points = <String>[
      'north',
      'north-east',
      'east',
      'south-east',
      'south',
      'south-west',
      'west',
      'north-west',
    ];
    return points[((degrees / 45.0).round()) % 8];
  }

  static String _pathLabel(String pathType) {
    switch (pathType) {
      case 'MAIN_ROAD':
        return 'main road';
      case 'PEDESTRIAN_PATH':
        return 'pedestrian path';
      case 'GARDEN_PATH':
        return 'garden walking path';
      case 'SERVICE_ROAD':
        return 'service road';
      default:
        return 'campus path';
    }
  }

  static double _round1(double value) => (value * 10).round() / 10;
}

/// One undirected walkable path of the offline map.
class OfflineEdge {
  const OfflineEdge({
    required this.from,
    required this.to,
    required this.distanceMeters,
    required this.pathType,
    required this.accessible,
  });

  final String from;
  final String to;
  final double distanceMeters;
  final String pathType;
  final bool accessible;

  factory OfflineEdge.fromJson(Map<String, dynamic> json) => OfflineEdge(
        from: json['from'] as String,
        to: json['to'] as String,
        distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0,
        pathType: json['pathType'] as String? ?? 'PEDESTRIAN_PATH',
        accessible: json['accessible'] as bool? ?? true,
      );

  OfflineEdge reversed() => OfflineEdge(
        from: to,
        to: from,
        distanceMeters: distanceMeters,
        pathType: pathType,
        accessible: accessible,
      );
}

class _Path {
  const _Path(this.nodeIds, this.edges);

  final List<String> nodeIds;
  final List<OfflineEdge> edges;
}

/// Raised when the offline map cannot answer a request.
class OfflineRouteException implements Exception {
  const OfflineRouteException(this.message);

  final String message;

  @override
  String toString() => message;
}
