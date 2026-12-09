import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/campus_location.dart';
import '../state/navigation_state.dart';

/// Categorized campus directory. Tapping a facility focuses the 3D camera on
/// it and sets it as the destination.
class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openLocation(CampusLocation location) {
    final state = context.read<NavigationState>();
    state.setDestination(location);
    state.focusLocation(location.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NavigationState>();
    final results = state.searchLocations(_query);
    final grouped = state.groupedLocations;

    final categories = CampusLocation.categoryOrder
        .where((category) =>
            grouped.containsKey(category) &&
            (grouped[category]!
                .where((location) => results.contains(location))
                .isNotEmpty))
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Directory'),
        actions: [
          IconButton(
            tooltip: 'Back to map',
            icon: const Icon(Icons.map_outlined),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search the R1 Campus…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          if (state.loadingCampus)
            const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            )
          else if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(state.errorMessage!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: state.loadCampus,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final items = grouped[category]!
                    .where((location) => results.contains(location))
                    .toList(growable: false);
                return _CategorySection(
                  category: category,
                  locations: items,
                  onTap: _openLocation,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.category,
    required this.locations,
    required this.onTap,
  });

  final String category;
  final List<CampusLocation> locations;
  final ValueChanged<CampusLocation> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Row(
            children: [
              Icon(CampusLocation.iconForCategory(category),
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                CampusLocation.categoryLabelFor(category),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 8),
              Text('(${locations.length})', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              for (var i = 0; i < locations.length; i++) ...[
                _LocationTile(
                  location: locations[i],
                  onTap: () => onTap(locations[i]),
                ),
                if (i != locations.length - 1)
                  Divider(
                    height: 1,
                    indent: 64,
                    color: theme.colorScheme.outlineVariant,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LocationTile extends StatelessWidget {
  const _LocationTile({required this.location, required this.onTap});

  final CampusLocation location;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.primaryContainer,
        child: Icon(location.icon,
            size: 20, color: theme.colorScheme.onPrimaryContainer),
      ),
      title: Text(location.name,
          style: theme.textTheme.bodyLarge
              ?.copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(
        location.description,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.near_me_outlined, size: 20),
    );
  }
}
