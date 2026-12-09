package com.rungta.campusnav.dsa;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Deque;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Breadth-First Search over the unweighted view of the campus graph.
 *
 * <p>BFS explores vertices level by level, so the first time the destination is reached the path
 * has the fewest possible edges (fewest path segments / turns). It does NOT minimise metres —
 * that is Dijkstra's job. Time complexity O(V + E), space O(V).</p>
 */
public class BfsRouter {

    private final CampusGraph graph;

    public BfsRouter(CampusGraph graph) {
        this.graph = graph;
    }

    public RouteResult findRoute(String sourceId, String destinationId) {
        if (!graph.contains(sourceId) || !graph.contains(destinationId)) {
            return RouteResult.notFound();
        }
        if (sourceId.equals(destinationId)) {
            CampusNode node = graph.getNode(sourceId);
            return new RouteResult(List.of(node), List.of(), 0);
        }

        Map<String, String> parent = new HashMap<>();       // childId -> parentId
        Map<String, CampusEdge> arrivingEdge = new HashMap<>(); // childId -> edge from parent
        Set<String> visited = new HashSet<>();
        Deque<String> queue = new ArrayDeque<>();

        visited.add(sourceId);
        queue.add(sourceId);

        while (!queue.isEmpty()) {
            String current = queue.poll();
            if (current.equals(destinationId)) {
                break;
            }
            // Level-order expansion
            for (CampusEdge edge : graph.getNeighbours(current)) {
                String next = edge.getDestinationId();
                if (!visited.add(next)) {
                    continue;
                }
                parent.put(next, current);
                arrivingEdge.put(next, edge);
                queue.add(next);
            }
        }

        if (!visited.contains(destinationId)) {
            return RouteResult.notFound(); // campus graph is disconnected for this pair
        }
        return rebuild(sourceId, destinationId, parent, arrivingEdge);
    }

    private RouteResult rebuild(String sourceId,
                                String destinationId,
                                Map<String, String> parent,
                                Map<String, CampusEdge> arrivingEdge) {
        List<CampusNode> reversedNodes = new ArrayList<>();
        List<CampusEdge> reversedEdges = new ArrayList<>();

        String cursor = destinationId;
        reversedNodes.add(graph.getNode(cursor));
        while (!cursor.equals(sourceId)) {
            CampusEdge edge = arrivingEdge.get(cursor);
            reversedEdges.add(edge);
            cursor = parent.get(cursor);
            reversedNodes.add(graph.getNode(cursor));
        }
        Collections.reverse(reversedNodes);
        Collections.reverse(reversedEdges);

        double total = reversedEdges.stream().mapToDouble(CampusEdge::getDistanceMeters).sum();
        return new RouteResult(reversedNodes, reversedEdges, total);
    }
}
