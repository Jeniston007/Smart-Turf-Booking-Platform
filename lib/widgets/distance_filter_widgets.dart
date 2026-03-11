import 'package:flutter/material.dart';

class DistanceFilterChips extends StatelessWidget {
  final String selectedFilter;
  final Function(String) onFilterChanged;
  final bool isLoading;

  const DistanceFilterChips({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final filters = [
      {'value': 'all', 'label': 'All', 'icon': Icons.list},
      {'value': 'nearby', 'label': 'Nearby (<5km)', 'icon': Icons.near_me},
      {'value': 'medium', 'label': '5-15km', 'icon': Icons.location_on},
      {'value': 'far', 'label': '15-30km', 'icon': Icons.location_city},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: filters.map((filter) {
          final isSelected = selectedFilter == filter['value'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: isSelected,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    filter['icon'] as IconData,
                    size: 16,
                    color: isSelected ? colors.onPrimary : colors.onSurface,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    filter['label'] as String,
                    style: TextStyle(
                      color: isSelected ? colors.onPrimary : colors.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              onSelected: isLoading
                  ? null
                  : (selected) {
                      if (selected) {
                        onFilterChanged(filter['value'] as String);
                      }
                    },
              selectedColor: colors.primary,
              backgroundColor: colors.surfaceContainerHighest.withOpacity(0.5),
              checkmarkColor: colors.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class DistanceBadge extends StatelessWidget {
  final String distance;
  final String? category;

  const DistanceBadge({
    super.key,
    required this.distance,
    this.category,
  });

  Color _getCategoryColor(String? category) {
    switch (category) {
      case 'nearby':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'far':
        return Colors.deepOrange;
      case 'very_far':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon(String? category) {
    switch (category) {
      case 'nearby':
        return Icons.near_me;
      case 'medium':
        return Icons.directions_walk;
      case 'far':
        return Icons.directions_car;
      case 'very_far':
        return Icons.flight;
      default:
        return Icons.location_on;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getCategoryColor(category);
    final icon = _getCategoryIcon(category);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            distance,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class ProximitySearchButton extends StatelessWidget {
  final bool isActive;
  final bool isLoading;
  final VoidCallback onPressed;

  const ProximitySearchButton({
    super.key,
    required this.isActive,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      child: FilledButton.icon(
        onPressed: isLoading ? null : onPressed,
        icon: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.onPrimary,
                ),
              )
            : Icon(
                isActive ? Icons.location_on : Icons.location_off,
                size: 18,
              ),
        label: Text(
          isActive
              ? 'Using Location'
              : isLoading
                  ? 'Getting Location...'
                  : 'Search Nearby',
          style: const TextStyle(fontSize: 13),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: isActive ? colors.primary : colors.surfaceContainerHighest,
          foregroundColor: isActive ? colors.onPrimary : colors.onSurface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}

class TurfDistanceStats extends StatelessWidget {
  final Map<String, dynamic> stats;

  const TurfDistanceStats({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (stats.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outline.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics, color: colors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Search Results',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildStatItem(
                context,
                'Total',
                '${stats['total']}',
                Icons.stadium,
                colors.primary,
              ),
              _buildStatItem(
                context,
                'Within 5km',
                '${stats['within_5km']}',
                Icons.near_me,
                Colors.green,
              ),
              _buildStatItem(
                context,
                'Within 10km',
                '${stats['within_10km']}',
                Icons.directions_walk,
                Colors.orange,
              ),
              _buildStatItem(
                context,
                'Closest',
                '${stats['closest_distance'].toStringAsFixed(1)} km',
                Icons.star,
                Colors.amber,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                    ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
