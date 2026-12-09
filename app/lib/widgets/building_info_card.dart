import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/campus_location.dart';
import '../state/navigation_state.dart';

/// Info card for a campus facility selected in the 3D canvas or the directory.
class BuildingInfoCard extends StatelessWidget {
  const BuildingInfoCard({super.key, required this.location});

  final CampusLocation location;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.read<NavigationState>();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primary,
                  child: Icon(location.icon,
                      size: 20, color: theme.colorScheme.onPrimary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(location.name,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        '${location.categoryLabel} · approx. x ${location.x.round()}, '
                        'z ${location.z.round()} m',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: state.clearFocus,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(location.description, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => state.setSource(location),
                    icon: const Icon(Icons.trip_origin, size: 18),
                    label: const Text('Start here'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => state.setDestination(location),
                    icon: const Icon(Icons.flag, size: 18),
                    label: const Text('Go here'),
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
