import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/campus_location.dart';
import '../models/route_result.dart';
import '../state/navigation_state.dart';
import '../widgets/campus_web_view.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/navigation_hud.dart';
import '../widgets/route_sheet.dart';
import 'directory_screen.dart';

/// Full-screen 3D campus with floating search bars and the route sheet.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final navigating = context.watch<NavigationState>().navActive;
    return Scaffold(
      // Do not resize the 3D WebView when the keyboard opens: resizing the
      // Android WebView surface can leave it black.
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: CampusWebView()),
          // In navigation mode the search panel and sheet give the screen to
          // the turn banner and the live progress panel.
          if (!navigating) const SafeArea(bottom: false, child: _SearchPanel()),
          if (!navigating) const RouteSheet(),
          if (navigating) const NavigationHud(),
        ],
      ),
    );
  }
}

class _SearchPanel extends StatelessWidget {
  const _SearchPanel();

  Future<void> _pick(BuildContext context, {required bool isSource}) async {
    final state = context.read<NavigationState>();
    final picked = await showLocationPicker(
      context,
      title: isSource ? 'Choose start point' : 'Choose destination',
      selectedId: isSource ? state.source?.id : state.destination?.id,
    );
    if (picked == null || !context.mounted) {
      return;
    }
    if (isSource) {
      state.setSource(picked);
    } else {
      state.setDestination(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NavigationState>();
    final theme = Theme.of(context);

    if (state.compactPanel) {
      return _CompactPanel(state: state);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Material(
        elevation: 10,
        color: theme.colorScheme.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        shadowColor: Colors.black26,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: theme.colorScheme.primary,
                    child: Icon(Icons.view_in_ar,
                        size: 20, color: theme.colorScheme.onPrimary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('R1 Campus Navigator',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                          'Rungta International Skills University',
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Campus directory',
                    icon: const Icon(Icons.list_alt_outlined),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DirectoryScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        _EndpointTile(
                          label: 'From',
                          location: state.source,
                          icon: Icons.trip_origin,
                          color: const Color(0xFF18A558),
                          onTap: () => _pick(context, isSource: true),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Divider(
                              height: 1,
                              indent: 34,
                              color: theme.colorScheme.outlineVariant),
                        ),
                        _EndpointTile(
                          label: 'To',
                          location: state.destination,
                          icon: Icons.flag,
                          color: const Color(0xFFE53935),
                          onTap: () => _pick(context, isSource: false),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Swap',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.swap_vert),
                    onPressed: state.swapEndpoints,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Full-width toggle: on a 320 dp screen the labels need the row to
              // themselves, so the Route button moves down to the status row.
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<RouteAlgorithm>(
                  showSelectedIcon: false,
                  expandedInsets: EdgeInsets.zero,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 13)),
                  ),
                  segments: const [
                    ButtonSegment<RouteAlgorithm>(
                      value: RouteAlgorithm.dijkstra,
                      label: Text('Shortest'),
                    ),
                    ButtonSegment<RouteAlgorithm>(
                      value: RouteAlgorithm.bfs,
                      label: Text('Fewest turns'),
                    ),
                  ],
                  selected: <RouteAlgorithm>{state.algorithm},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      state.setAlgorithm(selection.first);
                    }
                  },
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.layers_outlined,
                      size: 14, color: theme.colorScheme.outline),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      state.viewerStatus,
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: state.canRoute && !state.loadingRoute
                        ? state.calculateRoute
                        : null,
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(fontSize: 13),
                    ),
                    child: state.loadingRoute
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Route'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One-row panel used when a route is shown, so the 3D path is not covered.
class _CompactPanel extends StatelessWidget {
  const _CompactPanel({required this.state});

  final NavigationState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Material(
        elevation: 8,
        color: theme.colorScheme.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(20),
        shadowColor: Colors.black26,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => state.setCompactPanel(false),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            child: Row(
              children: [
                const Icon(Icons.trip_origin,
                    size: 16, color: Color(0xFF18A558)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    state.source?.name ?? 'Start',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(Icons.arrow_forward, size: 14),
                ),
                const Icon(Icons.flag, size: 16, color: Color(0xFFE53935)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    state.destination?.name ?? 'Destination',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Change locations',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_location_alt_outlined, size: 20),
                  onPressed: () => state.setCompactPanel(false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EndpointTile extends StatelessWidget {
  const _EndpointTile({
    required this.label,
    required this.location,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final CampusLocation? location;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.bodySmall),
                  Text(
                    location?.name ?? 'Tap to choose',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: location == null
                          ? theme.colorScheme.outline
                          : theme.colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.expand_more,
                size: 18, color: theme.colorScheme.outline),
          ],
        ),
      ),
    );
  }
}
