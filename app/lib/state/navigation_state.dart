import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' show Position;

import '../models/campus_location.dart';
import '../models/nav_progress.dart';
import '../models/route_result.dart';
import '../services/campus_api.dart';
import '../services/campus_viewer_controller.dart';
import '../services/live_location_service.dart';

/// Single source of truth for the UI: campus locations, selection, route mode,
/// the calculated route and the live navigation session.
class NavigationState extends ChangeNotifier {
  NavigationState({
    required this.api,
    required this.viewer,
    LiveLocationService? location,
  }) : location = location ?? LiveLocationService() {
    api.offlineMode.addListener(_onOfflineMode);
    viewer.status.addListener(_onViewerStatus);
    viewer.tappedLocationId.addListener(_onViewerTap);
    viewer.navProgress.addListener(_onNavProgress);
    viewer.navFollowPaused.addListener(_onFollowPaused);
  }

  static const double walkSpeedMetersPerSecond = 1.3;

  final CampusApi api;
  final CampusViewerController viewer;
  final LiveLocationService location;

  List<CampusLocation> locations = const <CampusLocation>[];
  CampusLocation? source;
  CampusLocation? destination;
  CampusLocation? focused;

  RouteAlgorithm algorithm = RouteAlgorithm.dijkstra;
  RouteResult? route;

  bool loadingCampus = false;
  bool loadingRoute = false;
  String? errorMessage;

  /// On small phones the search panel takes most of the screen. It collapses to
  /// one row after a route is calculated so the 3D path stays visible.
  bool compactPanel = false;

  /// Incremented on every tap inside the 3D canvas, so the sheet can open and
  /// show the info card for the tapped building.
  int viewerTapCount = 0;

  // ------------------------------------------------------------ navigation HUD

  bool navActive = false;
  bool navArrived = false;
  bool navSimulated = true;
  bool navFollowPaused = false;
  double navSpeed = 1;
  String navSourceLabel = 'Simulated walk';
  String? navNotice;
  double navRemainingMeters = 0;
  int navRemainingSeconds = 0;
  double navDistanceToNextTurn = 0;
  String navInstruction = '';
  NavTurnKind navTurn = NavTurnKind.straight;

  StreamSubscription<Position>? _gpsSubscription;

  String get viewerStatus => viewer.status.value;

  /// True while the campus map and routes come from the bundled offline copy.
  bool get offline => api.offlineMode.value;

  bool get canRoute =>
      source != null && destination != null && source!.id != destination!.id;

  /// Fraction of the route already walked, 0..1.
  double get navProgressFraction {
    final total = route?.totalDistanceMeters ?? 0;
    if (total <= 0) {
      return navArrived ? 1 : 0;
    }
    return ((total - navRemainingMeters) / total).clamp(0.0, 1.0);
  }

  Map<String, List<CampusLocation>> get groupedLocations {
    final grouped = <String, List<CampusLocation>>{};
    for (final location in locations) {
      grouped.putIfAbsent(location.category, () => <CampusLocation>[]).add(location);
    }
    return grouped;
  }

  // ------------------------------------------------------------------ loading

  Future<void> loadCampus() async {
    loadingCampus = true;
    errorMessage = null;
    notifyListeners();

    try {
      final fetched = await api.fetchLocations();
      locations = fetched;
      if (fetched.isNotEmpty) {
        source ??= _findById(fetched, 'R1_MAIN_GATE') ?? fetched.first;
      }
      // Align the 3D blocks with the coordinates used by the routing graph.
      await viewer.setCampusLayout(fetched);
    } on CampusApiException catch (error) {
      errorMessage = error.message;
    } finally {
      loadingCampus = false;
      notifyListeners();
    }
  }

  CampusLocation? _findById(List<CampusLocation> list, String id) {
    for (final location in list) {
      if (location.id == id) {
        return location;
      }
    }
    return null;
  }

  CampusLocation? locationById(String id) {
    for (final location in locations) {
      if (location.id == id) {
        return location;
      }
    }
    return null;
  }

  List<CampusLocation> searchLocations(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return locations;
    }
    return locations
        .where((location) =>
            location.name.toLowerCase().contains(needle) ||
            location.id.toLowerCase().contains(needle) ||
            location.categoryLabel.toLowerCase().contains(needle))
        .toList(growable: false);
  }

  // ------------------------------------------------------------------ selection

  void setSource(CampusLocation? location) {
    source = location;
    if (location != null) {
      focused = location;
      viewer.highlightLocation(location.id);
    }
    _onSelectionChanged();
  }

  void setDestination(CampusLocation? location) {
    destination = location;
    if (location != null) {
      focused = location;
      // No camera fly here: the route framing inside renderRoute owns the camera.
    }
    _onSelectionChanged();
  }

  void swapEndpoints() {
    final previousSource = source;
    source = destination;
    destination = previousSource;
    _onSelectionChanged();
  }

  void _onSelectionChanged() {
    _abortNavigation();
    route = null;
    errorMessage = null;
    viewer.clearRoute();
    notifyListeners();
    if (canRoute) {
      calculateRoute();
    } else {
      notifyListeners();
    }
  }

  void setCompactPanel(bool value) {
    if (compactPanel == value) {
      return;
    }
    compactPanel = value;
    notifyListeners();
  }

  void setAlgorithm(RouteAlgorithm next) {
    if (algorithm == next) {
      return;
    }
    algorithm = next;
    notifyListeners();
    if (canRoute) {
      calculateRoute();
    }
  }

  // ------------------------------------------------------------------ routing

  Future<void> calculateRoute() async {
    if (!canRoute || loadingRoute) {
      return;
    }
    _abortNavigation();
    loadingRoute = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = await api.fetchRoute(
        sourceId: source!.id,
        destinationId: destination!.id,
        algorithm: algorithm,
      );
      route = result;
      compactPanel = true;
      await viewer.renderRoute(result);
    } on CampusApiException catch (error) {
      route = null;
      errorMessage = error.message;
      await viewer.clearRoute();
    } finally {
      loadingRoute = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------ live navigation flow

  /// Starts the turn-by-turn session.
  ///
  /// [simulate] walks the puck along the route inside the 3D scene (no GPS).
  /// Otherwise the app asks for location permission and falls back to a
  /// simulated walk when GPS is not available, so a demo never gets stuck.
  Future<void> startNavigation({bool simulate = true, double speed = 1}) async {
    final activeRoute = route;
    if (activeRoute == null ||
        navActive ||
        loadingRoute ||
        activeRoute.waypoints.length < 2) {
      return;
    }

    navActive = true;
    navArrived = false;
    navSimulated = simulate;
    navSpeed = speed;
    navFollowPaused = false;
    navSourceLabel = simulate ? _simulationLabel(speed) : 'Live GPS';
    navNotice = null;
    navInstruction = activeRoute.steps.isEmpty
        ? 'Follow the highlighted route'
        : activeRoute.steps.first.instruction;
    navTurn = NavTurnKind.fromInstruction(navInstruction);
    navRemainingMeters = activeRoute.totalDistanceMeters;
    navRemainingSeconds =
        (activeRoute.totalDistanceMeters / walkSpeedMetersPerSecond).round();
    navDistanceToNextTurn = activeRoute.steps.isEmpty
        ? activeRoute.totalDistanceMeters
        : activeRoute.steps.first.distanceMeters;
    compactPanel = false;
    focused = null;
    notifyListeners();

    if (simulate) {
      await viewer.startLiveNavigation(activeRoute,
          simulate: true, speedMultiplier: speed);
      return;
    }

    final gpsReady = await _startGps(activeRoute);
    if (!gpsReady) {
      navSimulated = true;
      navSourceLabel = _simulationLabel(speed);
      navNotice = 'GPS is not available here. Simulating the walk instead.';
      await viewer.startLiveNavigation(activeRoute,
          simulate: true, speedMultiplier: speed);
    }
    notifyListeners();
  }

  Future<bool> _startGps(RouteResult activeRoute) async {
    try {
      final granted = await location.ensurePermission();
      if (!granted) {
        return false;
      }
      await viewer.startLiveNavigation(activeRoute, simulate: false);
      final polyline = activeRoute.waypoints
          .map((CampusLocation waypoint) => Offset(waypoint.x, waypoint.z))
          .toList(growable: false);

      _gpsSubscription = location.positions().listen(
        (Position position) {
          final raw = location.toCampus(position.latitude, position.longitude);
          final snap = location.snapToRoute(raw, polyline);
          viewer.updateUserPosition(
            snap.position.dx,
            0.25,
            snap.position.dy,
            snap.headingRadians,
          );
        },
        onError: (Object error) {
          navNotice = 'GPS signal lost. Tap Simulate walk to continue.';
          notifyListeners();
        },
      );
      return true;
    } catch (error) {
      debugPrint('[NavigationState] GPS unavailable: $error');
      return false;
    }
  }

  /// Changes the simulated walking speed (1x realistic, 3x demo).
  void setNavigationSpeed(double speed) {
    navSpeed = speed;
    viewer.setNavigationSpeed(speed);
    if (navSimulated) {
      navSourceLabel = _simulationLabel(speed);
    }
    notifyListeners();
  }

  String _simulationLabel(double speed) =>
      'Simulated ${speed.round()}x';

  void recenterNavigationCamera() {
    navFollowPaused = false;
    viewer.recenterNavigationCamera();
    notifyListeners();
  }

  /// Ends the session and goes back to the normal route view.
  Future<void> exitNavigation() async {
    final activeRoute = route;
    _stopGps();
    navActive = false;
    navArrived = false;
    navFollowPaused = false;
    navInstruction = '';
    navNotice = null;
    await viewer.stopLiveNavigation();
    notifyListeners();
    if (activeRoute != null) {
      await viewer.renderRoute(activeRoute);
    } else {
      viewer.resetCamera();
    }
  }

  void _abortNavigation() {
    if (!navActive) {
      return;
    }
    _stopGps();
    navActive = false;
    navArrived = false;
    navFollowPaused = false;
    navInstruction = '';
    viewer.stopLiveNavigation();
  }

  void _stopGps() {
    _gpsSubscription?.cancel();
    _gpsSubscription = null;
  }

  void _onFollowPaused() {
    final paused = viewer.navFollowPaused.value;
    if (navFollowPaused == paused) {
      return;
    }
    navFollowPaused = paused;
    notifyListeners();
  }

  void _onNavProgress() {
    final progress = viewer.navProgress.value;
    final activeRoute = route;
    if (progress == null || !navActive || activeRoute == null) {
      return;
    }

    navRemainingMeters = progress.remainingMeters;
    navRemainingSeconds = progress.remainingSeconds;
    _updateNextInstruction(activeRoute, progress.remainingMeters);

    if ((progress.arrived || progress.remainingMeters <= 0.5) && !navArrived) {
      navArrived = true;
      navRemainingMeters = 0;
      navRemainingSeconds = 0;
      navDistanceToNextTurn = 0;
      navInstruction = 'You have arrived at ${activeRoute.destination.name}';
      navTurn = NavTurnKind.arrive;
      _stopGps();
      // Celebratory arrival: pull back to the campus overview.
      viewer.resetCamera();
    }
    notifyListeners();
  }

  /// Picks the matching backend step, so the banner text stays the same as the
  /// route sheet.
  void _updateNextInstruction(RouteResult activeRoute, double remaining) {
    if (navArrived) {
      return;
    }
    final total = activeRoute.totalDistanceMeters;
    final traveled = (total - remaining).clamp(0.0, total);
    RouteStep? next;
    for (final step in activeRoute.steps) {
      if (step.isArrival) {
        continue;
      }
      if (step.cumulativeDistanceMeters > traveled + 0.5) {
        next = step;
        break;
      }
    }

    if (next == null) {
      navInstruction = 'Arrive at ${activeRoute.destination.name}';
      navDistanceToNextTurn = remaining;
      navTurn = NavTurnKind.arrive;
      return;
    }

    navInstruction = next.instruction;
    navDistanceToNextTurn =
        (next.cumulativeDistanceMeters - traveled).clamp(0.0, remaining);
    navTurn = NavTurnKind.fromInstruction(next.instruction);
  }

  // ------------------------------------------------------------------ 3D focus

  void focusLocation(String id) {
    final location = locationById(id);
    if (location == null) {
      return;
    }
    focused = location;
    viewer.focusLocation(id);
    notifyListeners();
  }

  void clearFocus() {
    focused = null;
    viewer.highlightLocation(null);
    notifyListeners();
  }

  void resetCamera() {
    viewer.resetCamera();
  }

  void _onViewerStatus() {
    notifyListeners();
  }

  void _onOfflineMode() {
    notifyListeners();
  }

  /// A building was tapped inside the 3D canvas.
  void _onViewerTap() {
    final id = viewer.tappedLocationId.value;
    if (id == null) {
      return;
    }
    final location = locationById(id);
    if (location == null) {
      return;
    }
    focused = location;
    viewerTapCount++;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopGps();
    api.offlineMode.removeListener(_onOfflineMode);
    viewer.status.removeListener(_onViewerStatus);
    viewer.tappedLocationId.removeListener(_onViewerTap);
    viewer.navProgress.removeListener(_onNavProgress);
    viewer.navFollowPaused.removeListener(_onFollowPaused);
    super.dispose();
  }
}
