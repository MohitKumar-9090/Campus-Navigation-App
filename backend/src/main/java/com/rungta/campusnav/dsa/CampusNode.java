package com.rungta.campusnav.dsa;

import java.util.Objects;

/**
 * Vertex of the campus navigation graph.
 *
 * <p>Coordinates are in metres, X = east, Z = north, Y = height (origin at the main gate).
 * They are ILLUSTRATIVE
 * placeholders kept in one place ({@code CampusSeedData}) so they can be calibrated against the
 * final Blender {@code campus_r1.glb} export.</p>
 */
public class CampusNode {

    private final String id;
    private final String name;
    private final String category;
    private final double x;
    private final double y;
    private final double z;
    private final int floor;
    private final String description;

    public CampusNode(String id,
                      String name,
                      String category,
                      double x,
                      double y,
                      double z,
                      int floor,
                      String description) {
        this.id = Objects.requireNonNull(id, "id");
        this.name = Objects.requireNonNull(name, "name");
        this.category = Objects.requireNonNull(category, "category");
        this.x = x;
        this.y = y;
        this.z = z;
        this.floor = floor;
        this.description = description;
    }

    public String getId() {
        return id;
    }

    public String getName() {
        return name;
    }

    public String getCategory() {
        return category;
    }

    public double getX() {
        return x;
    }

    public double getY() {
        return y;
    }

    public double getZ() {
        return z;
    }

    public int getFloor() {
        return floor;
    }

    public String getDescription() {
        return description;
    }

    /** Straight-line distance between two nodes in metres (used only for sanity checks). */
    public double planarDistanceTo(CampusNode other) {
        double dx = this.x - other.x;
        double dz = this.z - other.z;
        return Math.sqrt(dx * dx + dz * dz);
    }

    @Override
    public boolean equals(Object o) {
        if (this == o) {
            return true;
        }
        if (!(o instanceof CampusNode other)) {
            return false;
        }
        return id.equals(other.id);
    }

    @Override
    public int hashCode() {
        return id.hashCode();
    }

    @Override
    public String toString() {
        return "CampusNode{" + id + "}";
    }
}
