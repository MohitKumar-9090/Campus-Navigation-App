package com.rungta.campusnav.dto;

import java.util.List;

/** Response body of {@code GET /api/v1/locations}. */
public record LocationsResponse(
        int count,
        List<String> categories,
        String dataQualityNote,
        List<LocationDto> locations) {
}
