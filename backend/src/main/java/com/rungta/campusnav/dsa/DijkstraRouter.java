package com.rungta.campusnav.dsa;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.PriorityQueue;
import java.util.Set;

/**
 * Dijkstra's single-source shortest path with a binary-heap {@link PriorityQueue}.
 *
 * <p>Edge weights are walking distances in metres and are guaranteed non-negative. The method
 * returns the path with the minimum total walking distance, not the fewest segments.
 * Time complexity O((V + E) log V) with lazy deletion of stale queue entries.</p>
 */
public class DijkstraRouter {

    private final CampusGraph graph;

    public DijkstraRouter(CampusGraph graph) {
        this.graph = graph;
    }

    /** Queue entry ordered by distance; stale entries are skipped on poll. */
    private record QueueEntry(String nodeId, double distance) {
    }

    public RouteResult findRoute(String sourceId, String destinationId) {
        if (!graph.contains(sourceId) || !graph.contains(destinationId)) {
            return RouteResult.notFound();
        }
        if (sourceId.equals(destinationId)) {
            CampusNode node = graph.getNode(sourceId);
            return new RouteResult(List.of(node), List.of(), 0);
        }

        Map<String, Double> distance = new HashMap<>();
        Map<String, String> parent = new HashMap<>();
        Map<String, CampusEdge> arrivingEdge = new HashMap<>();
        Set<String> settled = new HashSet<>();

        for (CampusNode node : graph.getAllNodes()) {
            distance.put(node.getId(), Double.POSITIVE_INFINITY);
        }
        distance.put(sourceId, 0.0);

        PriorityQueue<QueueEntry> queue =
                new PriorityQueue<>(Comparator.comparingDouble(QueueEntry::distance));
        queue.add(new QueueEntry(sourceId, 0.0));

        while (!queue.isEmpty()) {
            QueueEntry entry = queue.poll();
            if (!settled.add(entry.nodeId())) {
                continue; // already reached with a shorter distance
            }
            if (entry.nodeId().equals(destinationId)) {
                break;
            }

            for (CampusEdge edge : graph.getNeighbours(entry.nodeId())) {
                String next = edge.getDestinationId();
                if (settled.contains(next)) {
                    continue;
                }
                double candidate = entry.distance() + edge.getDistanceMeters();
                if (candidate < distance.getOrDefault(next, Double.POSITIVE_INFINITY)) {
                    distance.put(next, candidate);
                    parent.put(next, entry.nodeId());
                    arrivingEdge.put(next, edge);
                    queue.add(new QueueEntry(next, candidate));
                }
            }
        }

        if (!distance.containsKey(destinationId) || distance.get(destinationId).isInfinite()) {
            return RouteResult.notFound();
        }
        return rebuild(sourceId, destinationId, parent, arrivingEdge, distance.get(destinationId));
    }

    private RouteResult rebuild(String sourceId,
                                String destinationId,
                                Map<String, String> parent,
                                Map<String, CampusEdge> arrivingEdge,
                                double total) {
        List<CampusNode> reversedNodes = new ArrayList<>();
        List<CampusEdge> reversedEdges = new ArrayList<>();

        String cursor = destinationId;
        reversedNodes.add(graph.getNode(cursor));
        while (!cursor.equals(sourceId)) {
            CampusEdge edge = arrivingEdge.get(cursor);
            if (edge == null) {
                return RouteResult.notFound();
            }
            reversedEdges.add(edge);
            cursor = parent.get(cursor);
            reversedNodes.add(graph.getNode(cursor));
        }
        Collections.reverse(reversedNodes);
        Collections.reverse(reversedEdges);
        return new RouteResult(reversedNodes, reversedEdges, total);
    }
}
