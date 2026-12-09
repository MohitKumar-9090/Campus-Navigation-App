package com.rungta.campusnav.dto;

import java.util.List;

/**
 * Response body of {@code GET /api/v1/route}.
 * {@code waypoints} are ordered and carry the (x, y, z) points the Flutter app sends to
 * {@code window.renderRoute(waypointsJson)} in the Three.js viewer.
 */
public record RouteResponse(
        String algorithm,
        LocationDto source,
        LocationDto destination,
        double totalDistanceMeters,
        int segmentCount,
        double estimatedWalkMinutes,
        String dataQualityNote,
        List<LocationDto> waypoints,
        List<RouteStepDto> steps) {
}
