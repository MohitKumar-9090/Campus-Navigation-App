package com.rungta.campusnav.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

/** MySQL mirror of {@link com.rungta.campusnav.dsa.CampusEdge}. */
@Entity
@Table(name = "campus_edge", indexes = {
        @Index(name = "idx_edge_source", columnList = "source_id"),
        @Index(name = "idx_edge_destination", columnList = "destination_id")
})
public class CampusEdgeEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "source_id", length = 64, nullable = false)
    private String sourceId;

    @Column(name = "destination_id", length = 64, nullable = false)
    private String destinationId;

    @Column(name = "distance_meters", nullable = false)
    private double distanceMeters;

    @Column(name = "path_type", length = 32, nullable = false)
    private String pathType;

    @Column(name = "accessible", nullable = false)
    private boolean accessible;

    public CampusEdgeEntity() {
    }

    public CampusEdgeEntity(String sourceId, String destinationId,
                            double distanceMeters, String pathType, boolean accessible) {
        this.sourceId = sourceId;
        this.destinationId = destinationId;
        this.distanceMeters = distanceMeters;
        this.pathType = pathType;
        this.accessible = accessible;
    }

    public Long getId() {
        return id;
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
}
