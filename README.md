# 3D Campus Navigation System — Rungta International Skills University (R1 Campus)

A mobile-first 3D campus navigation app for the R1 Campus in Bhilai, Chhattisgarh.

* **Backend:** Java 17+ / Spring Boot 3.3 / REST / MySQL (Spring Data JPA) with hand-written
  DSA classes: adjacency-list graph, BFS, Dijkstra, HashMap lookup.
* **Mobile app:** Flutter (Dart, Material 3), searchable location selectors, route mode toggle
  (Shortest Distance vs Fewest Turns), turn-by-turn panel, draggable bottom sheet.
* **3D view:** Three.js inside a `webview_flutter` WebView, local procedural R1 Campus layout,
  optional `campus_r1.glb` from Blender, glowing 3D route tube and an animated walker marker.

> **Data quality:** every distance (metres) and every `(x, y, z)` coordinate is an
> **illustrative placeholder**, kept in one place (`CampusSeedData.java` and the layout block in
> `index.html`) so it can be calibrated against the final Blender export. No dimension is
> presented as measured.

---

## 1. Folder structure

```
backend/                                  Spring Boot API + custom DSA
  pom.xml
  src/main/java/com/rungta/campusnav/
    CampusNavigationApplication.java
    config/WebConfig.java                 CORS for browser/Flutter-web development
    dsa/CampusNode.java                   vertex: id, name, category, x, y, z, floor, description
    dsa/CampusEdge.java                   weighted edge: source, destination, metres, pathType, accessible
    dsa/CampusGraph.java                  adjacency list + HashMap lookup + aliases
    dsa/BfsRouter.java                    fewest segments (level-order)
    dsa/DijkstraRouter.java               shortest distance (PriorityQueue)
    dsa/RouteResult.java
    domain/CampusNodeEntity.java          JPA entity (MySQL mirror)
    domain/CampusEdgeEntity.java
    repository/CampusNodeRepository.java
    repository/CampusEdgeRepository.java
    seed/CampusSeedData.java              verified R1 facilities + layout rules + coordinates
    service/NavigationService.java        facade: lookup, routing, walking instructions
    service/RouteAlgorithm.java
    service/DataSeeder.java               seeds MySQL on start-up
    dto/…                                 LocationDto, RouteResponse, RouteStepDto, …
    web/NavigationController.java         GET /api/v1/locations, /locations/{query}, /route
    web/ApiExceptionHandler.java
  src/main/resources/application.properties      MySQL (default)
  src/main/resources/application-demo.properties H2 in-memory (no MySQL needed)

app/                                      Flutter application
  pubspec.yaml
  lib/main.dart
  lib/theme/app_theme.dart
  lib/models/campus_location.dart
  lib/models/route_result.dart
  lib/services/campus_api.dart
  lib/services/campus_viewer_controller.dart   WebView + JS bridge
  lib/state/navigation_state.dart             state management (ChangeNotifier)
  lib/screens/home_screen.dart                3D campus + search bars + route sheet
  lib/screens/directory_screen.dart           categorized campus directory
  lib/widgets/campus_web_view.dart
  lib/widgets/location_picker_sheet.dart
  lib/widgets/route_sheet.dart
  lib/widgets/building_info_card.dart
  assets/3d_viewer/index.html                 Three.js viewer (procedural R1 layout)
  assets/3d_viewer/vendor/three-bundle.min.js bundled three.js (offline, no CDN)
  android/ ios/                               platform projects

tools/build_viewer_bundle.sh              rebuild the three.js bundle
tools/viewer_entry.js
docs/SETUP.md                             step-by-step run instructions
```

## 2. Quick start

```bash
# 1. Backend without MySQL (H2 in memory) — fastest way to see the API
cd backend
mvn spring-boot:run -Dspring-boot.run.profiles=demo

# 2. Backend with MySQL (see docs/SETUP.md for the database and env vars)
cd backend && mvn spring-boot:run

# 3. Flutter app
cd app
flutter pub get
flutter run                      # Android emulator uses 10.0.2.2:8080 automatically
```

Full instructions, including MySQL setup, a physical phone on your Wi-Fi and the Blender export:
**[docs/SETUP.md](docs/SETUP.md)**.

## 3. REST API

Base URL `http://localhost:8080`.

| Method | Path | Purpose |
|---|---|---|
| GET | `/api/v1/locations` | All searchable nodes + category keys |
| GET | `/api/v1/locations/{query}` | O(1) HashMap lookup by id, name or alias |
| GET | `/api/v1/route?source=&destination=&algorithm=DIJKSTRA\|BFS` | Route with 3D waypoints and steps |

Examples:

```bash
curl http://localhost:8080/api/v1/locations
curl http://localhost:8080/api/v1/locations/auditorium        # alias -> B_BLOCK
curl "http://localhost:8080/api/v1/route?source=R1_MAIN_GATE&destination=LIBRARY&algorithm=DIJKSTRA"
curl "http://localhost:8080/api/v1/route?source=WORKSHOP&destination=CHAI_ADDA&algorithm=BFS"
```

Route response (abridged):

```json
{
  "algorithm": "DIJKSTRA",
  "source": { "id": "WORKSHOP", "name": "Workshop", "x": 35, "y": 0, "z": 90, "category": "ACADEMIC" },
  "destination": { "id": "CHAI_ADDA", "name": "Chai Adda", "x": 128, "y": 0, "z": 108, "category": "FOOD" },
  "totalDistanceMeters": 102.0,
  "segmentCount": 3,
  "estimatedWalkMinutes": 1.3,
  "waypoints": [ { "id": "WORKSHOP", "x": 35, "y": 0, "z": 90 }, … ],
  "steps": [
    { "stepNumber": 1, "instruction": "Walk 43 m north-east along the garden walking path to Landscaped Garden.", "distanceMeters": 43.0, "pathType": "GARDEN_PATH", "accessible": true },
    …
    { "stepNumber": 4, "instruction": "Arrive at Chai Adda.", "pathType": "ARRIVAL" }
  ]
}
```

Errors return a JSON body with `status`, `message` and `path` (404 unknown location,
400 unknown algorithm / same source and destination).

## 4. Graph and algorithms

* `CampusGraph` stores `Map<String, List<CampusEdge>> adjacencyList` (sparse, O(V + E) memory) and
  `HashMap<String, CampusNode> locationLookup` keyed by id, normalised id, normalised name and
  aliases (`"a block"`, `"admission department"`, `"auditorium"` → the right vertex in O(1)).
* `BfsRouter.findRoute` – breadth-first, unweighted, returns the **fewest path segments**.
* `DijkstraRouter.findRoute` – binary-heap `PriorityQueue`, non-negative weights, returns the
  **minimum walking distance**.
* `NavigationService` resolves the search text, runs the chosen algorithm, computes the compass
  direction of every segment and builds the human-readable instructions.

The two modes are not the same route. Example (verified against the running API):

| Route | Fewest turns (BFS) | Shortest distance (Dijkstra) |
|---|---|---|
| Workshop → Chai Adda | 142 m / 2 segments (via Cemented Stage) | 102 m / 3 segments (via the garden) |
| A Block → Boys Hostel | 143 m / 3 segments | 127 m / 3 segments |

## 5. R1 Campus data and layout rules

20 facilities, 38 walkable paths. Category groups: Academic & Admin, Hostels, Food & Hangouts,
Sports, Outdoor & Open Spaces, Entrance, Parking.

Rules enforced in the data (and in the 3D layout):

* `AUDITORIUM` is **inside B Block** — it is an alias of `B_BLOCK`, never a separate vertex.
* `CEMENTED_STAGE` is a stage, not a café; `CHAI_ADDA` is a separate vertex.
* `JUICE_COUNTER` is adjacent to `MESS` (10 m edge).
* `LANDSCAPED_GARDEN` has walking paths and no parking inside it.
* A and B Blocks carry the Admission Department and the Auditorium in their descriptions.

## 6. 3D viewer

`app/assets/3d_viewer/index.html` runs Three.js `r160` (bundled locally, no CDN) and:

* builds a **procedural R1 Campus** (blocks, hostels, kiosks, stage, garden with walking paths,
  grounds, courts, parking, boundary wall, trees, path strips, labels);
* tries to load `campus_r1.glb`; when the file is absent the procedural layout stays and the app
  still runs;
* supports OrbitControls (rotate / pinch-zoom / two-finger pan) and raycast taps on buildings;
* exposes the Flutter bridge functions:
  * `window.renderRoute(waypointsJson)` – glowing `TubeGeometry` route + animated marker,
  * `window.clearRoute()`,
  * `window.focusLocation(id)` / `window.resetCamera()` / `window.highlightLocation(id)`,
  * `window.setCampusLayout(json)` – replace the 3D blocks with the API coordinates,
  * `window.loadCampusModelBase64(base64)` – load the bundled `.glb` without file-XHR,
  * `window.setModelOffset(x, y, z)` – align a model whose origin differs from the route coordinates.

Messages go back to Flutter on the `CampusBridge` channel: `ready`, `model`, `locationTap`, `error`.

## 7. What was checked

* `mvn -B -DskipTests package` – build success.
* API run with the `demo` profile: 20 locations seeded, 38 paths (H2), alias lookup, Dijkstra,
  BFS, 404 and 400 responses verified with `curl`.
* `flutter pub get` and `flutter analyze` – 0 errors (3 style infos in `home_screen.dart`).
* `flutter build apk --debug` – success (`app/build/app/outputs/flutter-apk/app-debug.apk`).
* **Run on an Android 16 emulator (320 × 640 dp, density 160) with `flutter run`.** Verified there:
  * the WebView loads the procedural R1 Campus, labels and status line;
  * a tap on a building sends `locationTap` and opens its info card (Canteen, Chai Adda);
  * a route draws as a glowing 3D tube with start/end pins, and the sheet shows metres, walk time
    and turn-by-turn steps (R1 Main Gate → Library: 91 m, 2 segments);
  * the mode toggle changes the route: Workshop → Chai Adda is 102 m / 3 segments with
    **Shortest distance (Dijkstra)** and 142 m / 2 segments with **Fewest turns (BFS)**;
  * the searchable location picker filters on typed text.
* The 3D viewer was also rendered in headless Chrome during development.

Problems found on the emulator and fixed:

1. `assets/3d_viewer/vendor/` was not bundled – a directory asset entry does not include
   subfolders. The bundle file is now listed explicitly in `pubspec.yaml`.
2. The search panel overflowed at 320 dp ("Shortes t" / "Fewe st turns"). The mode toggle is now
   full width and the Route button moved to the status row.
3. `ready` arrived after `model` and overwrote the status text. A flag keeps the model status.
4. The route camera framed the path too low, so buildings hid it, and the sheet covered the
   summary. The camera now looks down on the route, and the panel collapses to one row once a
   route exists (tap it to expand again).
5. Typing in the picker made the whole screen black: the Android WebView does not survive a
   resize for the keyboard. The home Scaffold now uses `resizeToAvoidBottomInset: false`.
6. The 12 s API timeout was too short for a cold emulator; it is now 25 s.
7. Choosing a destination flew the camera close to the building and fought the route framing.
   That extra fly is removed; only `renderRoute` moves the camera.

Distances, coordinates and route steps are approximate placeholders, as stated above.
