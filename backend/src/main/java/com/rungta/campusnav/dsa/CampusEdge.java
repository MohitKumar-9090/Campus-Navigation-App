package com.rungta.campusnav.dsa;

import java.util.Objects;

/**
 * Weighted, undirected edge of the campus graph. The walkable path is stored once and added to
 * the adjacency list of both endpoints by {@link CampusGraph#addUndirectedEdge}.
 */
public class CampusEdge {

    private final String sourceId;
    private final String destinationId;
    private final double distanceMeters;
    private final String pathType;
    private final boolean accessible;

    public CampusEdge(String sourceId,
                      String destinationId,
                      double distanceMeters,
                      String pathType,
                      boolean accessible) {
        if (distanceMeters < 0) {
            throw new IllegalArgumentException("Edge weight must be non-negative (Dijkstra constraint)");
        }
        this.sourceId = Objects.requireNonNull(sourceId, "sourceId");
        this.destinationId = Objects.requireNonNull(destinationId, "destinationId");
        this.distanceMeters = distanceMeters;
        this.pathType = Objects.requireNonNull(pathType, "pathType");
        this.accessible = accessible;
    }

    public String getSourceId() {
        return sourceId;
    }

    public String getDestinationId() {
        return destinationId;
    }

    public double getDistanceMeters() {
        return distanceMeters;
    }

    public String getPathType() {
        return pathType;
    }

    public boolean isAccessible() {
        return accessible;
    }

    /** The endpoint that is not {@code nodeId}, or {@code null} if the edge does not touch it. */
    public String otherEnd(String nodeId) {
        if (sourceId.equals(nodeId)) {
            return destinationId;
        }
        if (destinationId.equals(nodeId)) {
            return sourceId;
        }
        return null;
    }

    @Override
    public String toString() {
        return sourceId + " <-> " + destinationId + " (" + distanceMeters + " m, " + pathType + ")";
    }
}
