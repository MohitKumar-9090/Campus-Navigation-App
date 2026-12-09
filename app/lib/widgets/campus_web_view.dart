import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/campus_viewer_controller.dart';
import '../state/navigation_state.dart';

/// Embedded Three.js campus canvas.
///
/// The WebView is only available on Android/iOS (and macOS). On other desktop
/// targets a static placeholder is shown so the app still builds and runs.
class CampusWebView extends StatefulWidget {
  const CampusWebView({super.key});

  static bool get isSupported {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  State<CampusWebView> createState() => _CampusWebViewState();
}

class _CampusWebViewState extends State<CampusWebView> {
  CampusViewerController? _viewer;
  late final Future<void> _loading;

  @override
  void initState() {
    super.initState();
    if (!CampusWebView.isSupported) {
      _loading = Future<void>.value();
      return;
    }
    // The viewer instance lives in NavigationState; use the same one.
    _viewer = context.read<NavigationState>().viewer;
    _loading = _viewer!.assetLoad;
  }

  @override
  Widget build(BuildContext context) {
    if (_viewer == null) {
      return const _ViewerPlaceholder();
    }
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ColoredBox(
            color: Color(0xFFEAF2FB),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _ViewerPlaceholder(
            message: 'The 3D viewer could not start.\n${snapshot.error}',
          );
        }
        return WebViewWidget(controller: _viewer!.webViewController);
      },
    );
  }
}

class _ViewerPlaceholder extends StatelessWidget {
  const _ViewerPlaceholder({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFDCEAF8),
            colorScheme.primaryContainer.withValues(alpha: 0.55),
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.view_in_ar_outlined,
                  size: 72, color: colorScheme.primary),
              const SizedBox(height: 14),
              Text('3D campus view',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                message ??
                    'The 3D canvas runs in the Android or iOS app. '
                        'Search and routing are available here.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
