import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/campus_api.dart';
import 'services/campus_viewer_controller.dart';
import 'state/navigation_state.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const CampusNavigationApp());
}

class CampusNavigationApp extends StatefulWidget {
  const CampusNavigationApp({super.key});

  @override
  State<CampusNavigationApp> createState() => _CampusNavigationAppState();
}

class _CampusNavigationAppState extends State<CampusNavigationApp> {
  late final CampusApi _api;
  late final CampusViewerController _viewer;
  late final NavigationState _state;

  @override
  void initState() {
    super.initState();
    _api = CampusApi();
    _viewer = CampusViewerController();
    _state = NavigationState(api: _api, viewer: _viewer);
    // Load the campus directory; the 3D viewer starts with the first frame.
    _state.loadCampus();
  }

  @override
  void dispose() {
    _state.dispose();
    _viewer.dispose();
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<NavigationState>.value(
      value: _state,
      child: MaterialApp(
        title: 'R1 Campus Navigation',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const HomeScreen(),
      ),
    );
  }
}
