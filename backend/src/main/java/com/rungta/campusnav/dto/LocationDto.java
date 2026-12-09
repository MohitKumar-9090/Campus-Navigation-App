package com.rungta.campusnav.dto;

import com.rungta.campusnav.dsa.CampusNode;

/**
 * Searchable campus location returned by {@code GET /api/v1/locations}.
 * {@code approximate} is always true: coordinates wait for calibration with the Blender export.
 */
public record LocationDto(
        String id,
        String name,
        String category,
        double x,
        double y,
        double z,
        int floor,
        String description,
        boolean approximate) {

    public static LocationDto from(CampusNode node) {
        return new LocationDto(node.getId(), node.getName(), node.getCategory(),
                node.getX(), node.getY(), node.getZ(), node.getFloor(),
                node.getDescription(), true);
    }
}
