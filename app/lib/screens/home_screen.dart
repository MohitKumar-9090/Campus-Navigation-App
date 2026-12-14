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
          if (!navigating)
            const SafeArea(bottom: false, child: _SearchPanel()),
          if (!navigating) const RouteSheet(),
          if (navigating) const NavigationHud(),
        ],
      ),
    );
  }
}

/// Small floating pill that shows where the campus data comes from.
class _DataSourcePill extends StatelessWidget {
  const _DataSourcePill({required this.offline});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = offline ? const Color(0xFFB26A00) : theme.colorScheme.primary;
    return Tooltip(
      message: offline
          ? 'The server is not reachable. The app uses the saved campus map.'
          : 'Connected to the campus server.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              offline ? 'Offline' : 'Live',
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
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

    final Widget panel = state.compactPanel
        ? _CompactPanel(key: const ValueKey<bool>(true), state: state)
        : _FullPanel(key: const ValueKey<bool>(false), onPick: _pick, state: state);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.05),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: panel,
    );
  }
}

class _FullPanel extends StatelessWidget {
  const _FullPanel({super.key, required this.state, required this.onPick});

  final NavigationState state;
  final Future<void> Function(BuildContext context, {required bool isSource})
      onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              colorScheme.surface,
              Color.alphaBlend(
                  colorScheme.primary.withValues(alpha: 0.045),
                  colorScheme.surface),
            ],
          ),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          colorScheme.primary,
                          const Color(0xFF14875F),
                        ],
                      ),
                    ),
                    child: Icon(Icons.explore_rounded,
                        size: 21, color: colorScheme.onPrimary),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('R1 Campus Navigator',
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: 1),
                        Text(
                          'Rungta International Skills University',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: colorScheme.outline),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Campus directory',
                    visualDensity: VisualDensity.compact,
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
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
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
                            onTap: () => onPick(context, isSource: true),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Divider(
                                height: 1,
                                indent: 34,
                                color: colorScheme.outlineVariant),
                          ),
                          _EndpointTile(
                            label: 'To',
                            location: state.destination,
                            icon: Icons.flag_rounded,
                            color: const Color(0xFFE0453F),
                            onTap: () => onPick(context, isSource: false),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: IconButton(
                        tooltip: 'Swap',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.swap_vert_rounded, size: 20),
                        onPressed: state.swapEndpoints,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Full-width toggle: on a 320 dp screen the labels need the row to
              // themselves, so the Route button moves down to the status row.
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<RouteAlgorithm>(
                  showSelectedIcon: false,
                  expandedInsets: EdgeInsets.zero,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const WidgetStatePropertyAll(
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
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
              const SizedBox(height: 8),
              Row(
                children: [
                  if (state.offline)
                    const _DataSourcePill(offline: true)
                  else
                    Icon(Icons.layers_outlined,
                        size: 14, color: colorScheme.outline),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      state.viewerStatus,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.outline),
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
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      textStyle: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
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
  const _CompactPanel({super.key, required this.state});

  final NavigationState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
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
                          ?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(Icons.arrow_forward_rounded, size: 14),
                  ),
                  const Icon(Icons.flag_rounded,
                      size: 16, color: Color(0xFFE0453F)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      state.destination?.name ?? 'Destination',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (state.offline) ...<Widget>[
                    const SizedBox(width: 6),
                    const _DataSourcePill(offline: true),
                  ],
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
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 1),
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
            Icon(Icons.expand_more_rounded,
                size: 18, color: theme.colorScheme.outline),
          ],
        ),
      ),
    );
  }
}
