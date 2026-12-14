import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/nav_progress.dart';
import '../state/navigation_state.dart';

/// Google Maps style navigation overlay: turn banner on top, live progress at
/// the bottom. Shown only while a navigation session is active.
class NavigationHud extends StatelessWidget {
  const NavigationHud({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NavigationState>();
    if (!state.navActive) {
      return const SizedBox.shrink();
    }
    return Stack(
      children: <Widget>[
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
                  child: child,
                ),
              ),
              child: state.navArrived
                  ? const _ArrivalBanner(key: ValueKey<String>('arrived'))
                  : const _TurnBanner(key: ValueKey<String>('turn')),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: _ProgressPanel(state: state),
            ),
          ),
        ),
      ],
    );
  }
}

IconData turnIcon(NavTurnKind turn) {
  switch (turn) {
    case NavTurnKind.left:
      return Icons.turn_left;
    case NavTurnKind.slightLeft:
      return Icons.turn_slight_left;
    case NavTurnKind.right:
      return Icons.turn_right;
    case NavTurnKind.slightRight:
      return Icons.turn_slight_right;
    case NavTurnKind.uturn:
      return Icons.u_turn_left;
    case NavTurnKind.arrive:
      return Icons.flag_rounded;
    case NavTurnKind.straight:
      return Icons.straight;
  }
}

String distanceLabel(double meters) {
  if (meters >= 1000) {
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
  return '${meters.round()} m';
}

String timeLabel(int seconds) {
  if (seconds <= 0) {
    return '< 1 s';
  }
  if (seconds < 60) {
    return '$seconds s';
  }
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return rest == 0 ? '$minutes min' : '$minutes min $rest s';
}

/// Dark slate/green card with the next turn, like Google Maps.
class _TurnBanner extends StatelessWidget {
  const _TurnBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NavigationState>();
    final destination = state.route?.destination.name ?? 'destination';

    return Material(
      elevation: 12,
      color: const Color(0xFF12403A),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(turnIcon(state.navTurn), color: Colors.white, size: 30),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'In ${distanceLabel(state.navDistanceToNextTurn)}',
                    style: const TextStyle(
                      color: Color(0xFF8FF0C6),
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    state.navInstruction,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'then to $destination',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _SourceChip(label: state.navSourceLabel),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      margin: const EdgeInsets.only(left: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ArrivalBanner extends StatelessWidget {
  const _ArrivalBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NavigationState>();
    final destination = state.route?.destination.name ?? 'your destination';

    return Material(
      elevation: 12,
      color: const Color(0xFF14764A),
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Row(
          children: <Widget>[
            const Icon(Icons.celebration_rounded, color: Colors.white, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                    'You have arrived',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    destination,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: state.exitNavigation,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
              ),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom panel: remaining distance, remaining time, progress bar and actions.
class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.state});

  final NavigationState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = state.route?.totalDistanceMeters ?? 0;

    return Material(
      elevation: 14,
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  distanceLabel(state.navRemainingMeters),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: state.navArrived
                        ? const Color(0xFF14764A)
                        : theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    'left of ${distanceLabel(total)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const Spacer(),
                Icon(Icons.directions_walk,
                    size: 16, color: theme.colorScheme.outline),
                const SizedBox(width: 4),
                Text(
                  state.navArrived ? '0 s' : timeLabel(state.navRemainingSeconds),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: state.navProgressFraction,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            if (state.navNotice != null) ...<Widget>[
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Icon(Icons.info_outline,
                      size: 14, color: theme.colorScheme.outline),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      state.navNotice!,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                if (!state.navArrived)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: state.recenterNavigationCamera,
                    icon: Icon(
                      state.navFollowPaused
                          ? Icons.center_focus_strong
                          : Icons.center_focus_strong_outlined,
                      size: 18,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(fontSize: 12),
                      side: BorderSide(
                        color: state.navFollowPaused
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    label: Text(
                      state.navFollowPaused ? 'Recenter' : 'Following',
                    ),
                  ),
                ),
                if (!state.navArrived) const SizedBox(width: 8),
                if (!state.navArrived)
                  OutlinedButton(
                    onPressed: () => state.setNavigationSpeed(
                        state.navSpeed == 1 ? 3 : 1),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    child: Text('${state.navSpeed.round()}x'),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: state.exitNavigation,
                    icon: const Icon(Icons.close, size: 18),
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.error,
                      foregroundColor: theme.colorScheme.onError,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    label: Text(state.navArrived ? 'End navigation' : 'Exit'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
