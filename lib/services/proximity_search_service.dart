import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/services/ola_maps_service.dart';
import 'package:flutter/foundation.dart';

/// Enhanced turf with distance information
class TurfWithDistance {
  final TurfTemplate turf;
  final double distanceKm;
  final String distanceCategory;
  final String formattedDistance;

  TurfWithDistance({
    required this.turf,
    required this.distanceKm,
    required this.distanceCategory,
    required this.formattedDistance,
  });
}

class ProximitySearchService {
  final OlaMapsService _olaMapsService = OlaMapsService();

  /// Filter and sort turfs by proximity to user location
  /// Returns list of turfs sorted by distance (closest first)
  Future<List<TurfWithDistance>> filterTurfsByProximity({
    required List<TurfTemplate> turfs,
    required double userLat,
    required double userLng,
    double? maxDistanceKm,
    List<String>? distanceCategories,
  }) async {
    try {
      List<TurfWithDistance> turfsWithDistance = [];

      // Calculate distance for each turf
      for (var turf in turfs) {
        // Skip turfs without coordinates
        if (turf.latitude == null || turf.longitude == null) {
          debugPrint('Skipping turf ${turf.name} - no coordinates');
          continue;
        }

        // Calculate distance
        final distance = _olaMapsService.calculateDistance(
          userLat,
          userLng,
          turf.latitude!,
          turf.longitude!,
        );

        // Apply max distance filter if specified
        if (maxDistanceKm != null && distance > maxDistanceKm) {
          continue;
        }

        // Get distance category
        final category = _olaMapsService.getDistanceCategory(distance);

        // Apply category filter if specified
        if (distanceCategories != null &&
            distanceCategories.isNotEmpty &&
            !distanceCategories.contains(category)) {
          continue;
        }

        // Format distance for display
        final formattedDistance = _olaMapsService.formatDistance(distance);

        turfsWithDistance.add(TurfWithDistance(
          turf: turf,
          distanceKm: distance,
          distanceCategory: category,
          formattedDistance: formattedDistance,
        ));
      }

      // Sort by distance (closest first)
      turfsWithDistance.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

      return turfsWithDistance;
    } catch (e) {
      debugPrint('Error filtering turfs by proximity: $e');
      return [];
    }
  }

  /// Group turfs by distance categories
  /// Returns a map with categories as keys and list of turfs as values
  Map<String, List<TurfWithDistance>> groupTurfsByDistance(
    List<TurfWithDistance> turfs,
  ) {
    Map<String, List<TurfWithDistance>> grouped = {
      'nearby': [],
      'medium': [],
      'far': [],
      'very_far': [],
    };

    for (var turfWithDistance in turfs) {
      grouped[turfWithDistance.distanceCategory]?.add(turfWithDistance);
    }

    return grouped;
  }

  /// Get turfs within specific radius ranges
  /// Returns turfs in 10km, 20km, 30km circles
  Map<String, List<TurfWithDistance>> getTurfsInRadiusRanges(
    List<TurfWithDistance> turfs,
  ) {
    return {
      '0-10km': turfs.where((t) => t.distanceKm <= 10).toList(),
      '10-20km':
          turfs.where((t) => t.distanceKm > 10 && t.distanceKm <= 20).toList(),
      '20-30km':
          turfs.where((t) => t.distanceKm > 20 && t.distanceKm <= 30).toList(),
      '30km+': turfs.where((t) => t.distanceKm > 30).toList(),
    };
  }

  /// Get statistics about turf distribution
  Map<String, dynamic> getTurfDistributionStats(
    List<TurfWithDistance> turfs,
  ) {
    if (turfs.isEmpty) {
      return {
        'total': 0,
        'within_5km': 0,
        'within_10km': 0,
        'within_20km': 0,
        'within_30km': 0,
        'beyond_30km': 0,
        'average_distance': 0.0,
        'closest_distance': 0.0,
      };
    }

    return {
      'total': turfs.length,
      'within_5km': turfs.where((t) => t.distanceKm <= 5).length,
      'within_10km': turfs.where((t) => t.distanceKm <= 10).length,
      'within_20km': turfs.where((t) => t.distanceKm <= 20).length,
      'within_30km': turfs.where((t) => t.distanceKm <= 30).length,
      'beyond_30km': turfs.where((t) => t.distanceKm > 30).length,
      'average_distance': turfs.isEmpty
          ? 0.0
          : turfs.map((t) => t.distanceKm).reduce((a, b) => a + b) /
              turfs.length,
      'closest_distance': turfs.isEmpty ? 0.0 : turfs.first.distanceKm,
    };
  }

  /// Sort turfs by different criteria
  List<TurfWithDistance> sortTurfs(
    List<TurfWithDistance> turfs,
    String sortBy,
  ) {
    switch (sortBy) {
      case 'distance_asc':
        turfs.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
        break;
      case 'distance_desc':
        turfs.sort((a, b) => b.distanceKm.compareTo(a.distanceKm));
        break;
      case 'name_asc':
        turfs.sort((a, b) => a.turf.name.compareTo(b.turf.name));
        break;
      case 'name_desc':
        turfs.sort((a, b) => b.turf.name.compareTo(a.turf.name));
        break;
      default:
        // Default: sort by distance ascending
        turfs.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    }
    return turfs;
  }
}
