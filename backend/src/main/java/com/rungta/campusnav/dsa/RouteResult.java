package com.rungta.campusnav.dsa;

import java.util.List;

/** Result of a graph search: ordered vertices, the edges between them and the total weight. */
public class RouteResult {

    private final List<CampusNode> waypoints;
    private final List<CampusEdge> edges;
    private final double totalDistanceMeters;

    public RouteResult(List<CampusNode> waypoints, List<CampusEdge> edges, double totalDistanceMeters) {
        this.waypoints = List.copyOf(waypoints);
        this.edges = List.copyOf(edges);
        this.totalDistanceMeters = totalDistanceMeters;
    }

    public List<CampusNode> getWaypoints() {
        return waypoints;
    }

    public List<CampusEdge> getEdges() {
        return edges;
    }

    public double getTotalDistanceMeters() {
        return totalDistanceMeters;
    }

    /** Number of path segments (= turns + 1). */
    public int getSegmentCount() {
        return Math.max(0, waypoints.size() - 1);
    }

    public boolean isFound() {
        return !waypoints.isEmpty();
    }

    public static RouteResult notFound() {
        return new RouteResult(List.of(), List.of(), 0);
    }
}
