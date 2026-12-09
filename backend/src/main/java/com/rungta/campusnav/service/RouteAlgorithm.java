package com.rungta.campusnav.service;

/** Route strategy selected by the mobile app. */
public enum RouteAlgorithm {
    DIJKSTRA,
    BFS;

    public static RouteAlgorithm from(String raw) {
        if (raw == null || raw.isBlank()) {
            return DIJKSTRA;
        }
        try {
            return RouteAlgorithm.valueOf(raw.trim().toUpperCase());
        } catch (IllegalArgumentException ex) {
            throw new InvalidRouteRequestException(
                    "Unknown algorithm '" + raw + "'. Use DIJKSTRA or BFS.");
        }
    }
}
