package com.rungta.campusnav.service;

import com.rungta.campusnav.dsa.BfsRouter;
import com.rungta.campusnav.dsa.CampusEdge;
import com.rungta.campusnav.dsa.CampusGraph;
import com.rungta.campusnav.dsa.CampusNode;
import com.rungta.campusnav.dsa.DijkstraRouter;
import com.rungta.campusnav.dsa.RouteResult;
import com.rungta.campusnav.dto.LocationDto;
import com.rungta.campusnav.dto.LocationsResponse;
import com.rungta.campusnav.dto.RouteResponse;
import com.rungta.campusnav.dto.RouteStepDto;
import com.rungta.campusnav.seed.CampusSeedData;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * Navigation facade: resolves search text with the HashMap lookup, runs BFS or Dijkstra on the
 * in-memory adjacency-list graph, and turns the result into a JSON-ready route with human
 * readable walking instructions. No database call is made on the routing hot path.
 */
@Service
public class NavigationService {

    /** Average comfortable walking speed used only for the estimate shown in the UI. */
    private static final double WALKING_SPEED_METERS_PER_SECOND = 1.3;

    private final CampusGraph graph;
    private final BfsRouter bfsRouter;
    private final DijkstraRouter dijkstraRouter;

    public NavigationService() {
        this.graph = CampusSeedData.buildGraph();
        this.bfsRouter = new BfsRouter(graph);
        this.dijkstraRouter = new DijkstraRouter(graph);
    }

    // ------------------------------------------------------------------ lookups

    public CampusGraph getGraph() {
        return graph;
    }

    public LocationsResponse getAllLocations() {
        List<LocationDto> locations = graph.getAllNodes().stream()
                .map(LocationDto::from)
                .toList();

        List<String> categories = locations.stream()
                .map(LocationDto::category)
                .distinct()
                .sorted(Comparator.naturalOrder())
                .toList();

        return new LocationsResponse(locations.size(), categories,
                CampusSeedData.DATA_QUALITY_NOTE, locations);
    }

    /** O(1) HashMap lookup by id, normalised name or alias. */
    public LocationDto findLocation(String query) {
        CampusNode node = graph.findLocation(query);
        if (node == null) {
            throw new LocationNotFoundException(
                    "No campus location matches '" + query + "'. Use GET /api/v1/locations for the list.");
        }
        return LocationDto.from(node);
    }

    // ------------------------------------------------------------------ routing

    public RouteResponse findRoute(String sourceQuery, String destinationQuery, RouteAlgorithm algorithm) {
        CampusNode source = resolve(sourceQuery);
        CampusNode destination = resolve(destinationQuery);

        if (source.getId().equals(destination.getId())) {
            throw new InvalidRouteRequestException(
                    "Source and destination are the same location: " + source.getName());
        }

        RouteResult result = algorithm == RouteAlgorithm.BFS
                ? bfsRouter.findRoute(source.getId(), destination.getId())
                : dijkstraRouter.findRoute(source.getId(), destination.getId());

        if (!result.isFound()) {
            throw new InvalidRouteRequestException(
                    "No walkable path exists between " + source.getName() + " and " + destination.getName() + ".");
        }

        List<RouteStepDto> steps = buildSteps(result);
        double minutes = Math.round((result.getTotalDistanceMeters()
                / WALKING_SPEED_METERS_PER_SECOND / 60.0) * 10.0) / 10.0;

        return new RouteResponse(
                algorithm.name(),
                LocationDto.from(source),
                LocationDto.from(destination),
                round1(result.getTotalDistanceMeters()),
                result.getSegmentCount(),
                minutes,
                CampusSeedData.DATA_QUALITY_NOTE,
                result.getWaypoints().stream().map(LocationDto::from).toList(),
                steps);
    }

    private CampusNode resolve(String query) {
        CampusNode node = graph.findLocation(query);
        if (node == null) {
            String hint = graph.getAllNodes().isEmpty()
                    ? ""
                    : " Try one of: " + String.join(", ", suggestions());
            throw new LocationNotFoundException("Unknown campus location '" + query + "'." + hint);
        }
        return node;
    }

    private List<String> suggestions() {
        List<String> ids = new ArrayList<>();
        graph.getAllNodes().forEach(node -> ids.add(node.getId()));
        return ids.size() > 6 ? ids.subList(0, 6) : ids;
    }

    // ------------------------------------------------------------------ instructions

    private List<RouteStepDto> buildSteps(RouteResult result) {
        List<RouteStepDto> steps = new ArrayList<>();
        List<CampusNode> waypoints = result.getWaypoints();
        List<CampusEdge> edges = result.getEdges();

        if (waypoints.size() < 2) {
            return steps;
        }

        double cumulative = 0;
        int number = 1;
        for (int i = 0; i < edges.size(); i++) {
            CampusEdge edge = edges.get(i);
            CampusNode from = waypoints.get(i);
            CampusNode to = waypoints.get(i + 1);
            cumulative += edge.getDistanceMeters();

            String direction = compassDirection(from, to);
            String instruction = String.format(
                    "Walk %s %s along the %s to %s.",
                    formatMetres(edge.getDistanceMeters()),
                    direction,
                    pathLabel(edge.getPathType()),
                    to.getName());

            steps.add(new RouteStepDto(number++, from.getId(), to.getId(), instruction,
                    round1(edge.getDistanceMeters()), round1(cumulative),
                    edge.getPathType(), edge.isAccessible()));
        }

        CampusNode destination = waypoints.get(waypoints.size() - 1);
        steps.add(new RouteStepDto(number, destination.getId(), destination.getId(),
                "Arrive at " + destination.getName() + ".", 0, round1(cumulative),
                "ARRIVAL", true));
        return steps;
    }

    /** Eight-point compass bearing from the plan coordinates (north = +Z, east = +X). */
    private String compassDirection(CampusNode from, CampusNode to) {
        double east = to.getX() - from.getX();
        double north = to.getZ() - from.getZ();
        if (Math.abs(east) < 0.001 && Math.abs(north) < 0.001) {
            return "straight ahead";
        }
        double degrees = Math.toDegrees(Math.atan2(east, north));
        if (degrees < 0) {
            degrees += 360;
        }
        String[] points = {"north", "north-east", "east", "south-east",
                "south", "south-west", "west", "north-west"};
        int index = (int) Math.round(degrees / 45.0) % 8;
        return points[index];
    }

    private String pathLabel(String pathType) {
        return switch (pathType) {
            case "MAIN_ROAD" -> "main road";
            case "PEDESTRIAN_PATH" -> "pedestrian path";
            case "GARDEN_PATH" -> "garden walking path";
            case "SERVICE_ROAD" -> "service road";
            default -> "campus path";
        };
    }

    private String formatMetres(double metres) {
        return Math.round(metres) + " m";
    }

    private double round1(double value) {
        return Math.round(value * 10.0) / 10.0;
    }

    /** Used by the directory screen: distinct category keys in display order. */
    public Set<String> categories() {
        Set<String> keys = new LinkedHashSet<>();
        graph.getAllNodes().forEach(node -> keys.add(node.getCategory()));
        return keys;
    }
}
