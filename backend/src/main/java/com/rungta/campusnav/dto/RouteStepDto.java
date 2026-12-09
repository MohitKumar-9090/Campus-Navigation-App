package com.rungta.campusnav.dto;

/** One human-readable walking instruction of a route. */
public record RouteStepDto(
        int stepNumber,
        String fromId,
        String toId,
        String instruction,
        double distanceMeters,
        double cumulativeDistanceMeters,
        String pathType,
        boolean accessible) {
}
