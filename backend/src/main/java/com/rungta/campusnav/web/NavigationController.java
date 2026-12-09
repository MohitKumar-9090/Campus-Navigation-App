package com.rungta.campusnav.web;

import com.rungta.campusnav.dto.LocationDto;
import com.rungta.campusnav.dto.LocationsResponse;
import com.rungta.campusnav.dto.RouteResponse;
import com.rungta.campusnav.service.NavigationService;
import com.rungta.campusnav.service.RouteAlgorithm;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Public REST API of the campus navigation system.
 *
 * <pre>
 * GET /api/v1/locations
 * GET /api/v1/locations/{query}
 * GET /api/v1/route?source=A_BLOCK&amp;destination=LIBRARY&amp;algorithm=DIJKSTRA
 * </pre>
 */
@RestController
@RequestMapping(path = "/api/v1", produces = MediaType.APPLICATION_JSON_VALUE)
public class NavigationController {

    private final NavigationService navigationService;

    public NavigationController(NavigationService navigationService) {
        this.navigationService = navigationService;
    }

    /** All searchable campus nodes plus the list of category keys. */
    @GetMapping("/locations")
    public LocationsResponse locations() {
        return navigationService.getAllLocations();
    }

    /** O(1) lookup by id or normalised name, e.g. {@code a_block}, {@code auditorium}. */
    @GetMapping("/locations/{query}")
    public LocationDto location(@PathVariable String query) {
        return navigationService.findLocation(query);
    }

    /**
     * Calculates a walking route.
     *
     * @param source          location id or search text
     * @param destination     location id or search text
     * @param algorithm       {@code DIJKSTRA} (shortest distance, default) or {@code BFS} (fewest segments)
     */
    @GetMapping("/route")
    public RouteResponse route(
            @RequestParam String source,
            @RequestParam String destination,
            @RequestParam(defaultValue = "DIJKSTRA") String algorithm) {
        return navigationService.findRoute(source, destination, RouteAlgorithm.from(algorithm));
    }
}
