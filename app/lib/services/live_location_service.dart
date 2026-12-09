import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/painting.dart' show Offset;
import 'package:geolocator/geolocator.dart';

/// A GPS fix that has been snapped onto the active route.
class RouteSnap {
  const RouteSnap({
    required this.position,
    required this.segmentIndex,
    required this.headingRadians,
  });

  /// Campus metres: [position].dx is X (east), [position].dy is Z (north).
  final Offset position;
  final int segmentIndex;

  /// 0 = north (+Z), pi/2 = east (+X): same convention as the WebView.
  final double headingRadians;
}

/// Maps real GPS positions onto the Three.js campus plane.
///
/// The campus plane uses metres with X to the east and Z to the north. The
/// corner coordinates below are ILLUSTRATIVE placeholders: replace them with
/// the surveyed R1 Campus bounds before an outdoor demo.
class LiveLocationService {
  static const double campusMinX = 0;
  static const double campusMaxX = 250;
  static const double campusMinZ = 0;
  static const double campusMaxZ = 160;

  static const double southLat = 21.19000;
  static const double northLat = 21.19144;
  static const double westLng = 81.34800;
  static const double eastLng = 81.35041;

  /// Walking speed used for the remaining-time estimate, in m/s.
  static const double walkSpeedMetersPerSecond = 1.3;

  /// Affine latitude/longitude -> campus metres.
  Offset toCampus(double latitude, double longitude) {
    final tx = (longitude - westLng) / (eastLng - westLng);
    final tz = (latitude - southLat) / (northLat - southLat);
    return Offset(
      campusMinX + tx * (campusMaxX - campusMinX),
      campusMinZ + tz * (campusMaxZ - campusMinZ),
    );
  }

  /// Affine campus metres -> latitude/longitude (used for tuning the bounds).
  ({double latitude, double longitude}) toLatLng(double x, double z) => (
        latitude: southLat +
            (z - campusMinZ) / (campusMaxZ - campusMinZ) * (northLat - southLat),
        longitude: westLng +
            (x - campusMinX) / (campusMaxX - campusMinX) * (eastLng - westLng),
      );

  Future<bool> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return false;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  Stream<Position> positions() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 1,
        ),
      );

  /// Projects [raw] onto the route polyline so the puck stays on the path.
  RouteSnap snapToRoute(Offset raw, List<Offset> polyline) {
    if (polyline.length < 2) {
      return RouteSnap(position: raw, segmentIndex: 0, headingRadians: 0);
    }
    var bestDistance = double.infinity;
    var bestPoint = polyline.first;
    var bestIndex = 0;

    for (var i = 0; i < polyline.length - 1; i++) {
      final from = polyline[i];
      final to = polyline[i + 1];
      final segment = to - from;
      final lengthSquared = segment.distanceSquared;
      final relative = raw - from;
      var t = lengthSquared == 0
          ? 0.0
          : (relative.dx * segment.dx + relative.dy * segment.dy) /
              lengthSquared;
      t = t.clamp(0.0, 1.0);
      final projected = Offset(
        from.dx + segment.dx * t,
        from.dy + segment.dy * t,
      );
      final distance = (raw - projected).distanceSquared;
      if (distance < bestDistance) {
        bestDistance = distance;
        bestPoint = projected;
        bestIndex = i;
      }
    }

    final direction = polyline[bestIndex + 1] - polyline[bestIndex];
    final heading = direction.distance == 0
        ? 0.0
        : math.atan2(direction.dx, direction.dy);
    return RouteSnap(
      position: bestPoint,
      segmentIndex: bestIndex,
      headingRadians: heading,
    );
  }
}
