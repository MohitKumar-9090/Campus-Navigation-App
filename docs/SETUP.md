# Setup and run guide — R1 Campus Navigation

Follow the steps in order. Steps 1–3 give you a working API. Steps 4–6 give you the mobile app.

## 0. What you need

| Tool | Version used | Check |
|---|---|---|
| JDK | 17 or newer (built with 21) | `java -version` |
| Maven | 3.9+ | `mvn -v` |
| MySQL | 8.x (optional, see step 2) | `mysql --version` |
| Flutter | 3.24+ (built with 3.41) | `flutter doctor` |
| Android Studio / emulator | current | `flutter devices` |
| Node.js | 18+ (only to rebuild the 3D bundle) | `node -v` |

---

## 1. Start the API without MySQL (fastest check)

```bash
cd backend
mvn spring-boot:run -Dspring-boot.run.profiles=demo
```

The `demo` profile uses an in-memory H2 database. The routing graph lives in memory, so the
API works fully. Wait for `Started CampusNavigationApplication`, then:

```bash
curl http://localhost:8080/api/v1/locations
curl http://localhost:8080/api/v1/locations/auditorium
curl "http://localhost:8080/api/v1/route?source=A_BLOCK&destination=BOYS_HOSTEL&algorithm=DIJKSTRA"
curl "http://localhost:8080/api/v1/route?source=A_BLOCK&destination=BOYS_HOSTEL&algorithm=BFS"
```

The last two calls return different distances: Dijkstra gives the shortest walk, BFS gives the
fewest segments.

> Tip: you can also build once and run the jar:
> `mvn -DskipTests package && java -jar target/campus-navigation-1.0.0.jar --spring.profiles.active=demo`

---

## 2. MySQL setup (production profile)

1. Start MySQL and log in as an administrator:

   ```bash
   mysql -u root -p
   ```

2. Create the database and a dedicated user:

   ```sql
   CREATE DATABASE IF NOT EXISTS campus_navigation
     CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

   CREATE USER IF NOT EXISTS 'campus_app'@'localhost' IDENTIFIED BY 'ChangeMe123!';
   GRANT ALL PRIVILEGES ON campus_navigation.* TO 'campus_app'@'localhost';
   FLUSH PRIVILEGES;
   ```

   (The JDBC URL also has `createDatabaseIfNotExist=true`, but an explicit `CREATE DATABASE`
   avoids privilege problems on a locked-down server.)

3. Set the credentials. `application.properties` reads `DB_USER` and `DB_PASSWORD`
   (defaults: `root` / `root`).

   ```bash
   # macOS / Linux
   export DB_USER=campus_app
   export DB_PASSWORD='ChangeMe123!'

   # Windows PowerShell
   $env:DB_USER="campus_app"
   $env:DB_PASSWORD="ChangeMe123!"
   ```

4. Start the API with the default profile:

   ```bash
   cd backend
   mvn spring-boot:run
   ```

5. On start-up Hibernate creates `campus_node` and `campus_edge`, and `DataSeeder` inserts the
   20 facilities and 38 paths. Look for:

   ```
   Seeded 20 campus locations and 38 walkable paths.
   ```

   `app.seed.reset-on-startup=true` (in `application.properties`) re-seeds on every start. Set it
   to `false` if you edit the tables by hand.

   ```sql
   SELECT id, name, category FROM campus_node ORDER BY category, name;
   SELECT source_id, destination_id, distance_meters, path_type FROM campus_edge;
   ```

If seeding fails (for example no database connection), the API still answers, because routing
uses the in-memory graph. The warning is logged and the app keeps running.

---

## 3. API reference

| Method | Path | Notes |
|---|---|---|
| GET | `/api/v1/locations` | `count`, `categories`, `dataQualityNote`, `locations[]` |
| GET | `/api/v1/locations/{query}` | id, name, normalised name or alias. Unknown → 404 |
| GET | `/api/v1/route` | `source`, `destination`, `algorithm=DIJKSTRA` (default) or `BFS` |

Aliases include `auditorium` → B Block, `admission department` → A Block, `main gate` →
R1 Main Gate, `garden`, `stage`, `chai adda`, `juice counter`, `parking`, and more.

Example error:

```json
{
  "timestamp": "2026-12-09T12:45:36Z",
  "status": 404,
  "error": "Not Found",
  "message": "No campus location matches 'not_a_place'. Use GET /api/v1/locations for the list.",
  "path": "/api/v1/locations/not_a_place"
}
```

---

## 4. Run the Flutter app

```bash
cd app
flutter pub get
flutter devices          # pick an emulator or a connected phone
flutter run
```

### API address used by the app

| Where the app runs | Base URL |
|---|---|
| Android emulator | `http://10.0.2.2:8080` (automatic) |
| iOS simulator / desktop | `http://127.0.0.1:8080` (automatic) |
| Real phone on the same Wi-Fi | your computer's LAN IP, e.g. `http://192.168.1.20:8080` |

Override it at build time:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8080
```

For a real phone, allow port 8080 through the computer firewall and keep the phone and PC on the
same network. The Android manifest already has the `INTERNET` permission and
`android:usesCleartextTraffic="true"` (needed for plain HTTP during evaluation).

### What you can do in the app

1. Tap **From** / **To** to open the searchable location picker.
2. Switch between **Shortest** (Dijkstra) and **Fewest turns** (BFS). The route is recalculated,
   the 3D path is redrawn, the totals change.
3. Read the distance, walking time, segment count and turn-by-turn steps in the bottom sheet.
   Drag the sheet up or down.
4. Tap a building in the 3D view (or a waypoint chip) to open its info card, then **Start here**
   or **Go here**.
5. Open the campus directory (list icon, top right), search, and tap a facility: the camera flies
   to it and it becomes the destination.
6. Start live navigation: scroll the route sheet to **Start Navigation** (phone GPS) or
   **Simulate walk** (no GPS, works offline and on an emulator). Pick **1x** or **3x** speed.
   The HUD then shows the next turn, the distance to it, the distance and time left, and a
   progress bar. **Recenter camera** re-locks the chase camera; **Exit** stops navigation.
   On arrival the banner reads **You have arrived at …** and the camera returns to overview.

### Location permission

**Start Navigation** asks for the location permission on first use. The manifest already has
`ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`, and `iOS` has
`NSLocationWhenInUseUsageDescription`. If you deny it, the app falls back to the simulated walk
and nothing breaks — this is the intended way to demo on an emulator.

The GPS point is mapped to campus metres with an affine transform over a placeholder box
(`21.19000–21.19144 N`, `81.34800–81.35041 E` → X 0–250, Z 0–160) and snapped to the route.
Calibrate the bounds together with the building coordinates.

The 3D view reports progress on the `NavigationChannel` JS channel every 150 ms:

```json
{ "remainingMeters": 41.2, "remainingSeconds": 32, "currentSegmentIndex": 1,
  "nextInstruction": "Walk 30 m south to C Block.", "distanceToNextTurn": 18.4, "arrived": false }
```

Note: the 3D WebView runs on Android and iOS. On Windows/Linux desktop the app shows a
placeholder instead of the 3D canvas; search, directory and routing still work.

---

## 4b. Deploy the API on Render

`render.yaml` at the repository root and `backend/Dockerfile` are already set up.

1. Push the project to GitHub.
2. In Render: **New + → Blueprint**, choose the repository, apply. Render builds the Dockerfile
   and runs the API with `SPRING_PROFILES_ACTIVE=demo` (in-memory H2 database).
3. When the deploy says **Live**, open `https://<service-name>.onrender.com/api/v1/locations`.
4. Build the app against it:

   ```bash
   flutter run --dart-define=API_BASE_URL=https://<service-name>.onrender.com
   ```

Why this works on Render:

* the API reads the port from `PORT` (`server.port=${PORT:8080}`) and binds to `0.0.0.0`;
  a hardcoded `8080` makes the port scan fail with *No open ports detected*;
* the container starts with the `demo` profile, so it does not try to reach MySQL on
  `localhost` and crash;
* the health check path is `/api/v1/locations`.

If the deploy fails, check the Render log for the first error line. A cold free service sleeps
after 15 idle minutes; the first request then takes about 30 s.

For MySQL instead of H2, remove the `SPRING_PROFILES_ACTIVE` variable in the dashboard and set
`DB_URL`, `DB_USER` and `DB_PASSWORD` (the URL needs `?useSSL=false&allowPublicKeyRetrieval=true`).

## 5. Add the Blender campus model (`.glb`)

1. In Blender: `File → Export → glTF 2.0 (.glb)`.
   * Apply transforms, use metres, Y-up (the glTF default).
   * Keep the file small (draco compression or a low polygon count) — the mobile WebView loads it
     into memory.
2. Copy it to:

   ```
   app/assets/3d_viewer/campus_r1.glb
   ```

   The whole `assets/3d_viewer/` folder is declared in `pubspec.yaml`, so the file is bundled.
3. Run `flutter pub get` (if the folder content changed) and restart the app. The viewer loads
   the model and the status line at the top reads **R1 Campus model loaded**.
4. If the model origin does not match the routing coordinates (X east, Z north, Y up, metres),
   adjust the offset. Either:
   * call `window.setModelOffset(dx, dy, dz)` from Flutter after the model loads, or
   * change `modelOffset` in `index.html`, or
   * move the model to the origin in Blender before export.
5. Route coordinates come from the API (`CampusSeedData`). When the model is calibrated, update
   the coordinates in `CampusSeedData.java` and in the `DEFAULT_CAMPUS` block of `index.html`,
   then rebuild the backend.

Without the `.glb` the app uses the procedural R1 layout and stays fully usable.

---

## 6. Rebuilding the bundled Three.js (optional)

`app/assets/3d_viewer/vendor/three-bundle.min.js` was built from `three@0.160.1` with esbuild so
the WebView needs no internet. To rebuild it:

```bash
bash tools/build_viewer_bundle.sh
```

The script creates a temporary npm project, installs three + esbuild and writes the bundle back
into the app assets.

---

## 7. Troubleshooting

| Symptom | Fix |
|---|---|
| `Cannot reach the campus server` in the app | Backend not running, wrong `API_BASE_URL`, or firewall. On an emulator use `10.0.2.2`, not `localhost`. |
| `Communications link failure` on backend start | MySQL is not running, or `DB_USER` / `DB_PASSWORD` are wrong. Use the `demo` profile to work without MySQL. |
| API starts but tables are empty | Seeding warning in the log. Check the database user's privileges. Routing still works from memory. |
| 3D canvas is blank on the phone | Rebuild the app after `flutter pub get`; check `Logcat` for `[CampusViewer]`. Make sure `assets/3d_viewer/vendor/three-bundle.min.js` exists. |
| `3D engine bundle is missing` inside the WebView | Run `bash tools/build_viewer_bundle.sh`. |
| Status shows `Procedural R1 Campus layout` although you added the model | The file must be `app/assets/3d_viewer/campus_r1.glb`, lowercase, and the app must be restarted (hot reload does not re-bundle assets). |
| `flutter build apk` asks for an SDK | Install Android Studio and run `flutter doctor --android-licenses`. |

---

## 8. Calibration checklist before submission

1. Compare every building position with the campus blueprint and the supplied photographs.
2. Update `x`, `y`, `z` in `CampusSeedData.java` and the matching `DEFAULT_CAMPUS` entry in
   `index.html`.
3. Re-measure the edge distances in metres; keep the weights non-negative.
4. Keep the layout rules: the Auditorium stays inside B Block, the Juice Counter stays next to
   the Mess, Chai Adda stays separate from the Cemented Stage, and no parking inside the garden.
5. Export the calibrated `.glb` and repeat the route tests between modelled locations.
