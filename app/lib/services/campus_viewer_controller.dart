import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

import '../models/campus_location.dart';
import '../models/nav_progress.dart';
import '../models/route_result.dart';

/// Hosts the Three.js viewer in a WebView and speaks to it through the
/// `CampusBridge` JavaScript channel.
///
/// Calls made before the viewer is ready are queued and replayed on `ready`.
class CampusViewerController {
  CampusViewerController();

  static const String assetPath = 'assets/3d_viewer/index.html';
  static const String modelAssetPath = 'assets/3d_viewer/campus_r1.glb';

  final ValueNotifier<String> status =
      ValueNotifier<String>('Loading 3D campus…');
  final ValueNotifier<String?> tappedLocationId =
      ValueNotifier<String?>(null);

  /// Live navigation progress pushed by the Three.js engine, about 6 times
  /// per second.
  final ValueNotifier<NavProgress?> navProgress =
      ValueNotifier<NavProgress?>(null);

  /// True when the user dragged the map and the chase camera is paused.
  final ValueNotifier<bool> navFollowPaused = ValueNotifier<bool>(false);

  WebViewController? _webViewController;
  Future<void>? _assetLoad;
  bool _ready = false;
  bool _modelHandled = false;
  bool _modelReported = false;
  RouteResult? _pendingRoute;
  List<CampusLocation> _pendingLayout = const <CampusLocation>[];
  String? _pendingFocusId;

  bool get isReady => _ready;

  WebViewController get webViewController {
    final existing = _webViewController;
    if (existing != null) {
      return existing;
    }
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFEAF2FB))
      ..addJavaScriptChannel(
        'CampusBridge',
        onMessageReceived: _onBridgeMessage,
      )
      ..addJavaScriptChannel(
        'NavigationChannel',
        onMessageReceived: _onNavigationMessage,
      );
    _webViewController = controller;
    return controller;
  }

  /// Completes when the local viewer HTML has been loaded into the WebView.
  Future<void> get assetLoad {
    _assetLoad ??= webViewController.loadFlutterAsset(assetPath);
    return _assetLoad!;
  }

  // ------------------------------------------------------------------ bridge

  void _onBridgeMessage(JavaScriptMessage message) {
    debugPrint('[CampusViewer] ${message.message}');
    dynamic decoded;
    try {
      decoded = jsonDecode(message.message);
    } catch (_) {
      return;
    }
    if (decoded is! Map<String, dynamic>) {
      return;
    }
    switch (decoded['type']) {
      case 'ready':
        _ready = true;
        // The model message can arrive before ready; do not overwrite it.
        if (!_modelReported) {
          status.value = 'Loading campus model…';
        }
        _replayQueued();
        break;
      case 'model':
        _modelReported = true;
        final source = decoded['source'] as String? ?? 'procedural';
        status.value = source == 'glb' || source == 'glb-base64'
            ? 'R1 Campus model loaded'
            : 'Procedural R1 Campus layout';
        break;
      case 'locationTap':
        final id = decoded['id'] as String?;
        if (id != null) {
          tappedLocationId.value = id;
        }
        break;
      case 'error':
        status.value = decoded['message'] as String? ?? 'Viewer error';
        break;
    }
  }

  void _onNavigationMessage(JavaScriptMessage message) {
    dynamic decoded;
    try {
      decoded = jsonDecode(message.message);
    } catch (_) {
      return;
    }
    if (decoded is! Map<String, dynamic>) {
      return;
    }
    switch (decoded['type']) {
      case 'progress':
      case 'arrived':
        navProgress.value = NavProgress.fromJson(decoded);
        break;
      case 'followPaused':
        navFollowPaused.value = decoded['paused'] == true;
        break;
      case 'started':
        navFollowPaused.value = false;
        break;
    }
  }

  void _replayQueued() {
    if (_pendingLayout.isNotEmpty) {
      setCampusLayout(_pendingLayout);
    }
    _tryLoadBundledModel();
    final route = _pendingRoute;
    if (route != null) {
      _pendingRoute = null;
      renderRoute(route);
    }
    final focusId = _pendingFocusId;
    if (focusId != null) {
      _pendingFocusId = null;
      focusLocation(focusId);
    }
  }

  Future<void> _run(String script) async {
    final controller = _webViewController;
    if (controller == null || !_ready) {
      return;
    }
    try {
      await controller.runJavaScript(script);
    } catch (error) {
      debugPrint('[CampusViewer] JS failed: $error');
    }
  }

  // ------------------------------------------------------------------ model

  /// Loads `assets/3d_viewer/campus_r1.glb` when the Blender export is present.
  ///
  /// The WebView cannot XHR a `file://` asset, so the bytes are pushed to the
  /// viewer as base64 and parsed with GLTFLoader.parse().
  Future<void> _tryLoadBundledModel() async {
    if (_modelHandled) {
      return;
    }
    _modelHandled = true;
    try {
      final data = await rootBundle.load(modelAssetPath);
      if (data.lengthInBytes == 0) {
        return;
      }
      status.value = 'Loading campus_r1.glb…';
      final base64Model = base64Encode(data.buffer.asUint8List());
      await _run('window.loadCampusModelBase64("$base64Model");');
    } catch (_) {
      // No GLB bundled yet - the viewer keeps the procedural layout.
      debugPrint('[CampusViewer] campus_r1.glb not bundled; procedural layout kept.');
    }
  }

  // ------------------------------------------------------------------ commands

  Future<void> renderRoute(RouteResult route) async {
    if (!_ready) {
      _pendingRoute = route;
      return;
    }
    final payload = jsonEncode(route.waypointPayload);
    debugPrint('[CampusViewer] renderRoute ${route.waypointPayload.length} waypoints');
    await _run('window.renderRoute($payload);');
  }

  Future<void> clearRoute() async {
    _pendingRoute = null;
    await _run('window.clearRoute();');
  }

  Future<void> focusLocation(String locationId) async {
    if (!_ready) {
      _pendingFocusId = locationId;
      return;
    }
    await _run('window.focusLocation(${jsonEncode(locationId)});');
  }

  Future<void> resetCamera() async {
    await _run('window.resetCamera();');
  }

  // ------------------------------------------------------------ live navigation

  /// Starts the Google Maps style walkthrough inside the 3D scene.
  Future<void> startLiveNavigation(
    RouteResult route, {
    required bool simulate,
    double speedMultiplier = 1.0,
  }) async {
    if (!_ready) {
      _pendingRoute = route;
      return;
    }
    navProgress.value = null;
    navFollowPaused.value = false;
    final payload = jsonEncode(route.waypointPayload);
    debugPrint('[CampusViewer] startLiveNavigation simulate=$simulate');
    await _run(
      'window.startLiveNavigation($payload, ${route.totalDistanceMeters}, '
      '${simulate ? 'true' : 'false'}, $speedMultiplier);',
    );
  }

  /// Feeds a real GPS fix, already mapped to campus metres (x east, z north).
  Future<void> updateUserPosition(
    double x,
    double y,
    double z,
    double headingRadians,
  ) async {
    await _run(
      'window.updateUserPosition($x, $y, $z, $headingRadians);',
    );
  }

  Future<void> setNavigationSpeed(double multiplier) async {
    await _run('window.setNavigationSpeed($multiplier);');
  }

  Future<void> recenterNavigationCamera() async {
    navFollowPaused.value = false;
    await _run('window.recenterNavigationCamera();');
  }

  Future<void> stopLiveNavigation() async {
    navProgress.value = null;
    navFollowPaused.value = false;
    await _run('window.stopLiveNavigation();');
  }

  Future<void> highlightLocation(String? locationId) async {
    await _run(
        'window.highlightLocation(${locationId == null ? 'null' : jsonEncode(locationId)});');
  }

  /// Sends the backend coordinates so the 3D blocks match the routing graph.
  Future<void> setCampusLayout(List<CampusLocation> locations) async {
    if (!_ready) {
      _pendingLayout = locations;
      return;
    }
    final payload =
        jsonEncode(locations.map((location) => location.toJson()).toList());
    await _run('window.setCampusLayout($payload);');
  }

  void dispose() {
    status.dispose();
    tappedLocationId.dispose();
    navProgress.dispose();
    navFollowPaused.dispose();
    _webViewController = null;
  }
}
