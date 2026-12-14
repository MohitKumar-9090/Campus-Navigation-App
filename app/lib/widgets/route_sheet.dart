import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/campus_location.dart';
import '../models/route_result.dart';
import '../state/navigation_state.dart';
import 'building_info_card.dart';

/// Bottom draggable sheet: route summary, turn-by-turn steps and building info.
class RouteSheet extends StatefulWidget {
  const RouteSheet({super.key});

  @override
  State<RouteSheet> createState() => _RouteSheetState();
}

class _RouteSheetState extends State<RouteSheet> {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  int _lastTapCount = 0;

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  /// A tap on a building must show its info card, so open the sheet if it is low.
  void _expandForFocus(NavigationState state) {
    if (state.viewerTapCount == _lastTapCount) {
      return;
    }
    _lastTapCount = state.viewerTapCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_sheetController.isAttached) {
        return;
      }
      if (_sheetController.size < 0.8) {
        // Open fully: the summary comes first, the tapped building's card below it.
        _sheetController.animateTo(
          0.88,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NavigationState>();
    _expandForFocus(state);
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      controller: _sheetController,
      initialChildSize: 0.26,
      minChildSize: 0.12,
      maxChildSize: 0.9,
      snap: true,
      snapSizes: const <double>[0.12, 0.26, 0.9],
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
            children: [
              Center(
                child: Container(
                  width: 46,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              // Route summary first: on a small screen the sheet starts low and
              // the distance/steps must be visible without scrolling.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SizeTransition(
                    sizeFactor: animation,
                    axisAlignment: -1,
                    child: child,
                  ),
                ),
                child: state.route != null
                    ? _RouteSummary(
                        key: ValueKey<String>(state.route!.algorithm +
                            state.route!.totalDistanceMeters.toString()),
                        route: state.route!,
                      )
                    : const _EmptyState(key: ValueKey<String>('empty')),
              ),
              if (state.errorMessage != null) _ErrorCard(message: state.errorMessage!),
              if (state.focused != null)
                BuildingInfoCard(location: state.focused!),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NavigationState>();
    final theme = Theme.of(context);

    if (state.loadingCampus) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Plan your walk', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Pick a start point and a destination above, then choose '
            'shortest distance or fewest turns.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          const _HintRow(
            icon: Icons.touch_app_outlined,
            text: 'Tap a building in the 3D view to see its details.',
          ),
          const SizedBox(height: 8),
          const _HintRow(
            icon: Icons.wifi_off_rounded,
            text:
                'No server? The app keeps working with the saved campus map.',
          ),
          const SizedBox(height: 8),
          const _HintRow(
            icon: Icons.info_outline,
            text: 'Distances and 3D positions are approximate and will be '
                'calibrated with the final campus model.',
          ),
        ],
      ),
    );
  }
}

class _HintRow extends StatelessWidget {
  const _HintRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 17, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.read<NavigationState>();
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(top: 12),
      color: theme.colorScheme.errorContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_off_outlined,
                    color: theme.colorScheme.onErrorContainer, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: state.locations.isEmpty
                    ? state.loadCampus
                    : state.calculateRoute,
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.onErrorContainer,
                ),
                child: const Text('Retry'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteSummary extends StatelessWidget {
  const _RouteSummary({super.key, required this.route});

  final RouteResult route;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.read<NavigationState>();
    final isDijkstra = route.algorithm == 'DIJKSTRA';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${route.source.name} → ${route.destination.name}',
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: 'Reset camera',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.center_focus_strong_outlined),
              onPressed: state.resetCamera,
            ),
          ],
        ),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                isDijkstra ? 'Shortest distance · Dijkstra' : 'Fewest turns · BFS',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (state.offline) ...<Widget>[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFB26A00).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Offline route',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: const Color(0xFFB26A00),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              _Stat(
                icon: Icons.straighten_rounded,
                value: route.distanceLabel,
                label: 'distance',
              ),
              _Stat(
                icon: Icons.directions_walk_rounded,
                value: route.timeLabel,
                label: 'estimated',
              ),
              _Stat(
                icon: Icons.alt_route_rounded,
                value: '${route.segmentCount}',
                label: route.segmentCount == 1 ? 'segment' : 'segments',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _NavigationLauncher(route: route),
        const SizedBox(height: 14),
        Row(
          children: [
            Text('Turn-by-turn', style: theme.textTheme.titleSmall),
            const SizedBox(width: 8),
            Expanded(
              child: Divider(color: theme.colorScheme.outlineVariant),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...route.steps.map((step) => _StepTile(step: step)),
        if (route.waypoints.length > 2) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: route.waypoints
                .skip(1)
                .take(route.waypoints.length - 2)
                .map((CampusLocation waypoint) => ActionChip(
                      avatar: Icon(waypoint.icon, size: 16),
                      label: Text(waypoint.name),
                      onPressed: () => state.focusLocation(waypoint.id),
                    ))
                .toList(growable: false),
          ),
        ],
      ],
    );
  }
}

/// Primary "Start Navigation" action plus a Simulate Walk shortcut, so the
/// walkthrough also works on an emulator without GPS.
class _NavigationLauncher extends StatefulWidget {
  const _NavigationLauncher({required this.route});

  final RouteResult route;

  @override
  State<_NavigationLauncher> createState() => _NavigationLauncherState();
}

class _NavigationLauncherState extends State<_NavigationLauncher> {
  double _speed = 1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.read<NavigationState>();
    final fast = _speed == 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => state.startNavigation(simulate: false),
            icon: const Icon(Icons.navigation_rounded, size: 20),
            label: const Text('Start Navigation'),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => state.startNavigation(simulate: true, speed: _speed),
                icon: const Icon(Icons.play_circle_outline, size: 18),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  textStyle: const TextStyle(fontSize: 13),
                ),
                label: const Text('Simulate walk'),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Simulation speed',
              child: OutlinedButton(
                onPressed: () => setState(() => _speed = fast ? 1 : 3),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(52, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  textStyle: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
                child: Text(fast ? '3x' : '1x'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Simulate walk moves the marker along the route without GPS.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: theme.colorScheme.primary),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  value,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step});

  final RouteStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = step.isArrival;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? theme.colorScheme.primary
                  : theme.colorScheme.primaryContainer,
            ),
            alignment: Alignment.center,
            child: done
                ? Icon(Icons.flag_rounded,
                    size: 14, color: theme.colorScheme.onPrimary)
                : Text('${step.stepNumber}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onPrimaryContainer,
                    )),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.instruction, style: theme.textTheme.bodyMedium),
                if (!done) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${step.pathTypeLabel} · ${step.distanceMeters.round()} m'
                    '${step.accessible ? '' : ' · steps, not step-free'}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
