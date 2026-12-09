package com.rungta.campusnav.dsa;

import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Sparse campus graph.
 *
 * <ul>
 *   <li>Adjacency list: {@code Map<String, List<CampusEdge>>} — one entry per vertex, only the
 *       walkable paths are stored, so memory grows with paths, not with V².</li>
 *   <li>HashMap location lookup: id, normalised id, normalised name and aliases all map to the
 *       same vertex for O(1) resolution ("A_BLOCK", "a block", "admission department", ...).</li>
 * </ul>
 *
 * Custom implementation on purpose — no external graph library is used.
 */
public class CampusGraph {

    private final Map<String, List<CampusEdge>> adjacencyList = new HashMap<>();
    private final Map<String, CampusNode> locationLookup = new HashMap<>();
    private final Map<String, String> aliasToId = new HashMap<>();

    // ------------------------------------------------------------------ nodes

    public void addNode(CampusNode node, Collection<String> aliases) {
        locationLookup.put(node.getId(), node);
        locationLookup.put(normalize(node.getId()), node);
        locationLookup.put(normalize(node.getName()), node);
        adjacencyList.putIfAbsent(node.getId(), new ArrayList<>());

        if (aliases != null) {
            for (String alias : aliases) {
                String key = normalize(alias);
                if (key.isEmpty() || key.equals(node.getId())) {
                    continue;
                }
                aliasToId.put(key, node.getId());
                locationLookup.putIfAbsent(key, node);
            }
        }
    }

    /**
     * Adds a two-way walkable path. Both directions share the same weight and path type, which is
     * correct for campus walking paths.
     */
    public void addUndirectedEdge(CampusEdge edge) {
        requireNode(edge.getSourceId());
        requireNode(edge.getDestinationId());

        adjacencyList.get(edge.getSourceId()).add(edge);
        // Store a mirrored edge so the neighbour list of the other endpoint is complete.
        adjacencyList.get(edge.getDestinationId()).add(new CampusEdge(
                edge.getDestinationId(),
                edge.getSourceId(),
                edge.getDistanceMeters(),
                edge.getPathType(),
                edge.isAccessible()));
    }

    private void requireNode(String id) {
        if (!adjacencyList.containsKey(id)) {
            throw new IllegalArgumentException("Unknown campus node: " + id);
        }
    }

    // ----------------------------------------------------------------- queries

    /** O(1) lookup by id, normalised id, normalised name or alias. Returns {@code null} if absent. */
    public CampusNode findLocation(String query) {
        if (query == null || query.isBlank()) {
            return null;
        }
        CampusNode direct = locationLookup.get(normalize(query));
        if (direct != null) {
            return direct;
        }
        String id = aliasToId.get(normalize(query));
        return id == null ? null : locationLookup.get(id);
    }

    public boolean contains(String id) {
        return adjacencyList.containsKey(id);
    }

    public CampusNode getNode(String id) {
        return locationLookup.get(id);
    }

    public Collection<CampusNode> getAllNodes() {
        return Collections.unmodifiableCollection(locationLookup.values().stream()
                .distinct()
                .sorted((a, b) -> a.getName().compareToIgnoreCase(b.getName()))
                .toList());
    }

    public List<CampusEdge> getNeighbours(String nodeId) {
        return adjacencyList.getOrDefault(nodeId, List.of());
    }

    public int nodeCount() {
        return adjacencyList.size();
    }

    public int edgeCount() {
        int degree = adjacencyList.values().stream().mapToInt(List::size).sum();
        return degree / 2; // undirected: every path was stored twice
    }

    /**
     * Normalises a user query: lowercase, trimmed, and every run of non-alphanumeric characters
     * becomes one underscore. "  A Block " and "a-block" both become "a_block".
     */
    public static String normalize(String raw) {
        if (raw == null) {
            return "";
        }
        String lower = raw.toLowerCase(Locale.ROOT).trim();
        String replaced = lower.replaceAll("[^a-z0-9]+", "_");
        return replaced.replaceAll("^_+|_+$", "");
    }
}
