package com.rungta.campusnav.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/**
 * MySQL mirror of {@link com.rungta.campusnav.dsa.CampusNode}. The routing hot path reads the
 * in-memory graph; this table keeps the campus data editable and reportable.
 */
@Entity
@Table(name = "campus_node")
public class CampusNodeEntity {

    @Id
    @Column(name = "id", length = 64, nullable = false)
    private String id;

    @Column(name = "name", length = 120, nullable = false)
    private String name;

    @Column(name = "category", length = 32, nullable = false)
    private String category;

    @Column(name = "x") private double x;
    @Column(name = "y") private double y;
    @Column(name = "z") private double z;

    @Column(name = "floor")
    private int floor;

    @Column(name = "description", length = 500)
    private String description;

    public CampusNodeEntity() {
    }

    public CampusNodeEntity(String id, String name, String category,
                            double x, double y, double z, int floor, String description) {
        this.id = id;
        this.name = name;
        this.category = category;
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
}
