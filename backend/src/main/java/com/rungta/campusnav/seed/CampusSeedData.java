package com.rungta.campusnav.seed;

import com.rungta.campusnav.dsa.CampusEdge;
import com.rungta.campusnav.dsa.CampusGraph;
import com.rungta.campusnav.dsa.CampusNode;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Single source of truth for the R1 Campus (Rungta International Skills University, Bhilai).
 *
 * <p><b>IMPORTANT — data quality:</b> every coordinate in this class is an ILLUSTRATIVE
 * placeholder. X is east, Z is north, Y is height, unit = metre, origin = R1 Main Gate area
 * (the gate sits at the south edge, so Z grows as you walk into the campus).
 * Distances are approximate walking distances between the corresponding points. Calibrate both
 * against the final Blender {@code campus_r1.glb} export; no dimension is presented as measured.</p>
 *
 * <p><b>Layout rules that MUST be kept:</b></p>
 * <ul>
 *   <li>AUDITORIUM is inside B Block — it is not a separate building.</li>
 *   <li>CEMENTED_STAGE is a stage, not a café. It is separate from CHAI_ADDA.</li>
 *   <li>JUICE_COUNTER is adjacent to MESS.</li>
 *   <li>LANDSCAPED_GARDEN has walking paths and no parking inside it.</li>
 * </ul>
 */
public final class CampusSeedData {

    public static final String DATA_QUALITY_NOTE =
            "Coordinates and distances are approximate illustrative placeholders; "
                    + "calibrate them with the final Blender campus_r1.glb export.";

    private CampusSeedData() {
    }

    // ---------------------------------------------------------------- categories
    public static final String ACADEMIC = "ACADEMIC";
    public static final String RESIDENTIAL = "RESIDENTIAL";
    public static final String FOOD = "FOOD";
    public static final String SPORTS = "SPORTS";
    public static final String OUTDOOR = "OUTDOOR";
    public static final String ENTRANCE = "ENTRANCE";
    public static final String PARKING = "PARKING";

    // ---------------------------------------------------------------- path types
    public static final String MAIN_ROAD = "MAIN_ROAD";
    public static final String PEDESTRIAN_PATH = "PEDESTRIAN_PATH";
    public static final String GARDEN_PATH = "GARDEN_PATH";
    public static final String SERVICE_ROAD = "SERVICE_ROAD";

    /** Search aliases so "admission department" or "auditorium" resolve in O(1). */
    private static final Map<String, List<String>> ALIASES = new LinkedHashMap<>();

    static {
        ALIASES.put("R1_MAIN_GATE", List.of("main gate", "gate", "entrance gate", "r1 gate"));
        ALIASES.put("A_BLOCK", List.of("admission", "admission department", "a block"));
        ALIASES.put("B_BLOCK", List.of("b block", "auditorium", "b block auditorium"));
        ALIASES.put("C_BLOCK", List.of("c block"));
        ALIASES.put("PHARMACY_BLOCK", List.of("pharmacy", "pharmacy block"));
        ALIASES.put("LIBRARY", List.of("central library", "library building"));
        ALIASES.put("BOYS_HOSTEL", List.of("boys hostel", "boy hostel"));
        ALIASES.put("GIRLS_HOSTEL", List.of("girls hostel", "girl hostel"));
        ALIASES.put("CANTEEN", List.of("canteen", "cafeteria"));
        ALIASES.put("MESS", List.of("mess", "dining hall"));
        ALIASES.put("JUICE_COUNTER", List.of("juice counter", "juice corner", "juice shop"));
        ALIASES.put("CHAI_ADDA", List.of("chai adda", "tea stall", "chai"));
        ALIASES.put("WORKSHOP", List.of("workshop", "workshop block"));
        ALIASES.put("FOOTBALL_CRICKET_GROUND", List.of("football ground", "cricket ground", "ground"));
        ALIASES.put("BASKETBALL_COURT", List.of("basketball", "basketball court"));
        ALIASES.put("BADMINTON_COURT", List.of("badminton", "badminton court"));
        ALIASES.put("VOLLEYBALL_GROUND", List.of("volleyball", "volleyball court"));
        ALIASES.put("LANDSCAPED_GARDEN", List.of("garden", "landscaped garden", "park"));
        ALIASES.put("CEMENTED_STAGE", List.of("stage", "cemented stage"));
        ALIASES.put("PARKING_AREA", List.of("parking", "car parking", "two wheeler parking"));
    }

    // ---------------------------------------------------------------- vertices
    /**
     * 20 verified R1 Campus facilities. {@code floor} is 0 for ground-level facilities.
     * The Auditorium is a room inside B Block (first floor), never a vertex of its own.
     */
    public static List<CampusNode> nodes() {
        List<CampusNode> nodes = new ArrayList<>();

        nodes.add(new CampusNode("R1_MAIN_GATE", "R1 Main Gate", ENTRANCE,
                110, 0, 5, 0, "Main entrance of the R1 Campus from the Bhilai approach road."));
        nodes.add(new CampusNode("PARKING_AREA", "Parking Area", PARKING,
                150, 0, 20, 0, "Visitor and staff parking beside the main entrance road."));
        nodes.add(new CampusNode("C_BLOCK", "C Block", ACADEMIC,
                55, 0, 55, 0, "Academic block on the west side of the campus."));
        nodes.add(new CampusNode("A_BLOCK", "A Block (Admission Department)", ACADEMIC,
                100, 0, 62, 0, "Admission Department and administrative offices."));
        nodes.add(new CampusNode("B_BLOCK", "B Block", ACADEMIC,
                145, 0, 62, 0, "Academic block that contains the AUDITORIUM on its first floor."));
        nodes.add(new CampusNode("PHARMACY_BLOCK", "Pharmacy Block", ACADEMIC,
                175, 0, 62, 0, "Pharmacy department block, east of B Block."));
        nodes.add(new CampusNode("LIBRARY", "Library", ACADEMIC,
                120, 0, 88, 0, "Central library with reading halls, north of A Block."));
        nodes.add(new CampusNode("WORKSHOP", "Workshop", ACADEMIC,
                35, 0, 90, 0, "Workshop and laboratory block on the west side."));
        nodes.add(new CampusNode("CANTEEN", "Canteen", FOOD,
                150, 0, 98, 0, "Main canteen serving snacks and meals."));
        nodes.add(new CampusNode("MESS", "Mess", FOOD,
                182, 0, 102, 0, "Dining mess for hostel students."));
        nodes.add(new CampusNode("JUICE_COUNTER", "Juice Counter", FOOD,
                192, 0, 102, 0, "Juice counter next to the Mess."));
        nodes.add(new CampusNode("CHAI_ADDA", "Chai Adda", FOOD,
                128, 0, 108, 0, "Tea hangout point, separate from the Cemented Stage."));
        nodes.add(new CampusNode("CEMENTED_STAGE", "Cemented Stage", OUTDOOR,
                108, 0, 118, 0, "Open cemented stage for events. Not a food stall."));
        nodes.add(new CampusNode("LANDSCAPED_GARDEN", "Landscaped Garden", OUTDOOR,
                72, 0, 112, 0, "Garden with landscaping and walking paths. No parking inside."));
        nodes.add(new CampusNode("FOOTBALL_CRICKET_GROUND", "Football / Cricket Ground", SPORTS,
                45, 0, 147, 0, "Large ground used for football and cricket."));
        nodes.add(new CampusNode("VOLLEYBALL_GROUND", "Volleyball Ground", SPORTS,
                20, 0, 120, 0, "Volleyball ground at the west edge of the campus."));
        nodes.add(new CampusNode("BASKETBALL_COURT", "Basketball Court", SPORTS,
                90, 0, 140, 0, "Basketball court between the garden and the main ground."));
        nodes.add(new CampusNode("BADMINTON_COURT", "Badminton Court", SPORTS,
                118, 0, 143, 0, "Badminton court beside the stage and the ground."));
        nodes.add(new CampusNode("BOYS_HOSTEL", "Boys Hostel", RESIDENTIAL,
                205, 0, 125, 0, "Boys residential hostel on the east side."));
        nodes.add(new CampusNode("GIRLS_HOSTEL", "Girls Hostel", RESIDENTIAL,
                228, 0, 95, 0, "Girls residential hostel near the Mess and Juice Counter."));

        return nodes;
    }

    // ---------------------------------------------------------------- edges
    /**
     * Walkable paths. Distances are approximate metres (rounded Euclidean estimate between the
     * illustrative coordinates). All edges are non-negative, as Dijkstra requires.
     */
    public static List<CampusEdge> edges() {
        List<CampusEdge> edges = new ArrayList<>();

        // Entrance road and parking
        edges.add(edge("R1_MAIN_GATE", "PARKING_AREA", 45, MAIN_ROAD, true));
        edges.add(edge("R1_MAIN_GATE", "A_BLOCK", 58, MAIN_ROAD, true));
        edges.add(edge("R1_MAIN_GATE", "C_BLOCK", 74, MAIN_ROAD, true));
        edges.add(edge("PARKING_AREA", "A_BLOCK", 65, MAIN_ROAD, true));
        edges.add(edge("PARKING_AREA", "PHARMACY_BLOCK", 48, MAIN_ROAD, true));

        // Academic core
        edges.add(edge("A_BLOCK", "C_BLOCK", 47, PEDESTRIAN_PATH, true));
        edges.add(edge("A_BLOCK", "B_BLOCK", 45, PEDESTRIAN_PATH, true));
        edges.add(edge("A_BLOCK", "LIBRARY", 33, PEDESTRIAN_PATH, true));
        edges.add(edge("B_BLOCK", "PHARMACY_BLOCK", 30, PEDESTRIAN_PATH, true));
        edges.add(edge("B_BLOCK", "LIBRARY", 40, PEDESTRIAN_PATH, true));
        edges.add(edge("B_BLOCK", "CANTEEN", 36, PEDESTRIAN_PATH, true));
        edges.add(edge("C_BLOCK", "WORKSHOP", 40, PEDESTRIAN_PATH, true));

        // Food and hangout zone
        edges.add(edge("LIBRARY", "CHAI_ADDA", 28, PEDESTRIAN_PATH, true));
        edges.add(edge("LIBRARY", "CANTEEN", 32, PEDESTRIAN_PATH, true));
        edges.add(edge("LIBRARY", "CEMENTED_STAGE", 32, PEDESTRIAN_PATH, true));
        edges.add(edge("CHAI_ADDA", "CANTEEN", 24, PEDESTRIAN_PATH, true));
        edges.add(edge("CHAI_ADDA", "CEMENTED_STAGE", 22, PEDESTRIAN_PATH, true));
        edges.add(edge("CANTEEN", "MESS", 33, PEDESTRIAN_PATH, true));
        edges.add(edge("MESS", "JUICE_COUNTER", 10, PEDESTRIAN_PATH, true));

        // Hostels
        edges.add(edge("MESS", "BOYS_HOSTEL", 34, PEDESTRIAN_PATH, true));
        edges.add(edge("MESS", "GIRLS_HOSTEL", 46, PEDESTRIAN_PATH, true));
        edges.add(edge("JUICE_COUNTER", "GIRLS_HOSTEL", 38, PEDESTRIAN_PATH, true));
        edges.add(edge("BOYS_HOSTEL", "GIRLS_HOSTEL", 38, PEDESTRIAN_PATH, true));

        // Garden and stage paths (garden walking paths, no parking)
        edges.add(edge("WORKSHOP", "LANDSCAPED_GARDEN", 43, GARDEN_PATH, true));
        edges.add(edge("LANDSCAPED_GARDEN", "CEMENTED_STAGE", 37, GARDEN_PATH, true));
        edges.add(edge("LANDSCAPED_GARDEN", "BASKETBALL_COURT", 33, GARDEN_PATH, true));
        edges.add(edge("LANDSCAPED_GARDEN", "FOOTBALL_CRICKET_GROUND", 44, GARDEN_PATH, true));

        // Sports zone
        edges.add(edge("WORKSHOP", "FOOTBALL_CRICKET_GROUND", 58, PEDESTRIAN_PATH, true));
        edges.add(edge("VOLLEYBALL_GROUND", "FOOTBALL_CRICKET_GROUND", 37, PEDESTRIAN_PATH, true));
        edges.add(edge("VOLLEYBALL_GROUND", "LANDSCAPED_GARDEN", 52, PEDESTRIAN_PATH, true));
        edges.add(edge("FOOTBALL_CRICKET_GROUND", "BASKETBALL_COURT", 46, PEDESTRIAN_PATH, true));
        edges.add(edge("BASKETBALL_COURT", "BADMINTON_COURT", 28, PEDESTRIAN_PATH, true));
        edges.add(edge("CEMENTED_STAGE", "BADMINTON_COURT", 27, PEDESTRIAN_PATH, true));
        edges.add(edge("CEMENTED_STAGE", "BASKETBALL_COURT", 30, PEDESTRIAN_PATH, true));

        // Service links
        edges.add(edge("CEMENTED_STAGE", "CHAI_ADDA", 22, PEDESTRIAN_PATH, true));
        // Service road that curves around the west and south edge of the garden. It is one
        // straight segment but longer than the two garden cut-throughs, which is exactly the
        // case where BFS (fewest segments) and Dijkstra (fewest metres) pick different routes.
        edges.add(edge("WORKSHOP", "CEMENTED_STAGE", 120, SERVICE_ROAD, true));
        edges.add(edge("PHARMACY_BLOCK", "MESS", 41, SERVICE_ROAD, true));
        edges.add(edge("CANTEEN", "BOYS_HOSTEL", 62, SERVICE_ROAD, true));

        return edges;
    }

    private static CampusEdge edge(String a, String b, double metres, String type, boolean accessible) {
        return new CampusEdge(a, b, metres, type, accessible);
    }

    /** Builds the in-memory adjacency-list graph used by BFS and Dijkstra. */
    public static CampusGraph buildGraph() {
        CampusGraph graph = new CampusGraph();
        for (CampusNode node : nodes()) {
            graph.addNode(node, ALIASES.getOrDefault(node.getId(), List.of()));
        }
        for (CampusEdge edge : edges()) {
            graph.addUndirectedEdge(edge);
        }
        return graph;
    }
}
