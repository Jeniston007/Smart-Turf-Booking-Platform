import 'dart:convert';
import 'dart:math';
import 'package:turf/config/ola_maps_config.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class OlaMapsService {
  static String get _apiKey => OlaMapsConfig.apiKey;
  static String get _baseUrl => OlaMapsConfig.baseUrl;

  /// Geocode an address to get latitude and longitude
  /// Returns a Map with 'lat' and 'lng' keys, or null if failed
  Future<Map<String, double>?> geocodeAddress(String address) async {
    try {
      debugPrint('🔍 Geocoding address: $address');
      final encodedAddress = Uri.encodeComponent(address);
      final url = Uri.parse(
        '$_baseUrl/places/v1/geocode?address=$encodedAddress&api_key=$_apiKey',
      );

      debugPrint('🌐 Request URL: $url');

      final response = await http.get(url);
      debugPrint('📡 Response status: ${response.statusCode}');
      debugPrint('📄 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Ola Maps API returns 'geocodingResults' (not 'geocodes')
        if (data['geocodingResults'] != null &&
            data['geocodingResults'].isNotEmpty &&
            data['geocodingResults'][0]['geometry'] != null) {
          final location = data['geocodingResults'][0]['geometry']['location'];
          final coords = {
            'lat': (location['lat'] as num).toDouble(),
            'lng': (location['lng'] as num).toDouble(),
          };
          debugPrint('✅ Coordinates found: $coords');
          return coords;
        } else {
          debugPrint('❌ No geocodingResults in response or geometry missing');
          debugPrint('Full response data: $data');
        }
      } else {
        debugPrint('❌ Geocoding failed with status: ${response.statusCode}');
        debugPrint('Response body: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error geocoding address: $e');
    }

    return null;
  }

  /// Reverse geocode coordinates to get address
  /// Returns a formatted address string or null if failed
  Future<String?> reverseGeocode(double lat, double lng) async {
    try {
      final url = Uri.parse(
        '$_baseUrl/places/v1/reverse-geocode?latlng=$lat,$lng&api_key=$_apiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['results'] != null && data['results'].isNotEmpty) {
          return data['results'][0]['formatted_address'] as String?;
        }
      } else {
        debugPrint(
            'Reverse geocoding failed with status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error reverse geocoding: $e');
    }

    return null;
  }

  /// Calculate distance between two points using Haversine formula
  /// Returns distance in kilometers
  double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final distance = earthRadiusKm * c;

    return distance;
  }

  /// Convert degrees to radians
  double _toRadians(double degree) {
    return degree * pi / 180;
  }

  /// Format distance for display
  /// Returns formatted string like "1.5 km" or "500 m"
  String formatDistance(double distanceInKm) {
    if (distanceInKm < 1) {
      final meters = (distanceInKm * 1000).round();
      return '$meters m';
    } else {
      return '${distanceInKm.toStringAsFixed(1)} km';
    }
  }

  /// Get distance category for filtering
  /// Returns: 'nearby' (<5km), 'medium' (5-15km), 'far' (15-30km), 'very_far' (>30km)
  String getDistanceCategory(double distanceInKm) {
    if (distanceInKm < 5) {
      return 'nearby';
    } else if (distanceInKm < 15) {
      return 'medium';
    } else if (distanceInKm < 30) {
      return 'far';
    } else {
      return 'very_far';
    }
  }

  /// Calculate distance matrix for multiple destinations
  /// This could be useful for batch distance calculations
  Future<List<double>?> calculateDistanceMatrix({
    required double originLat,
    required double originLng,
    required List<Map<String, double>> destinations,
  }) async {
    try {
      // Prepare destinations string
      final destinationsStr =
          destinations.map((d) => '${d['lat']},${d['lng']}').join('|');

      final url = Uri.parse(
        '$_baseUrl/routing/v1/distanceMatrix?origins=$originLat,$originLng&destinations=$destinationsStr&api_key=$_apiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['rows'] != null && data['rows'].isNotEmpty) {
          final elements = data['rows'][0]['elements'] as List;
          return elements
              .map((e) => (e['distance']['value'] as num).toDouble() / 1000)
              .toList();
        }
      } else {
        debugPrint(
            'Distance matrix failed with status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error calculating distance matrix: $e');
    }

    return null;
  }

  /// Check if API key is configured
  bool isApiKeyConfigured() {
    return OlaMapsConfig.isConfigured;
  }

  /// Extract coordinates from Google Maps URL
  /// Supports various Google Maps URL formats
  /// For shortened URLs (maps.app.goo.gl), need to follow redirect
  Future<Map<String, double>?> extractCoordinatesFromGoogleMapsUrl(
      String url) async {
    try {
      debugPrint('🔗 Attempting to extract coordinates from: $url');

      // For shortened URLs like maps.app.goo.gl, we need to follow the redirect
      if (url.contains('maps.app.goo.gl') || url.contains('goo.gl')) {
        debugPrint('📍 Shortened URL detected, following redirect...');
        try {
          final client = http.Client();
          final request = http.Request('GET', Uri.parse(url));
          final streamedResponse = await client.send(request);
          final response = await http.Response.fromStream(streamedResponse);

          // Get the final URL after redirects
          final finalUrl = response.request?.url.toString() ?? url;
          debugPrint('🔀 Redirect resolved to: $finalUrl');

          // Now try to extract from the final URL
          url = finalUrl;
          client.close();
        } catch (e) {
          debugPrint('⚠️ Could not follow redirect: $e');
        }
      }

      // Pattern 1: @latitude,longitude (most common in expanded URLs)
      RegExp pattern1 = RegExp(r'@(-?\d+\.?\d*),(-?\d+\.?\d*)');
      var match = pattern1.firstMatch(url);

      if (match != null) {
        final coords = {
          'lat': double.parse(match.group(1)!),
          'lng': double.parse(match.group(2)!),
        };
        debugPrint('✅ Coordinates extracted (pattern @): $coords');
        return coords;
      }

      // Pattern 2: ?q=latitude,longitude
      RegExp pattern2 = RegExp(r'\?q=(-?\d+\.?\d*),(-?\d+\.?\d*)');
      match = pattern2.firstMatch(url);

      if (match != null) {
        final coords = {
          'lat': double.parse(match.group(1)!),
          'lng': double.parse(match.group(2)!),
        };
        debugPrint('✅ Coordinates extracted (pattern ?q=): $coords');
        return coords;
      }

      // Pattern 3: /place/ with coordinates
      RegExp pattern3 = RegExp(r'/place/[^/]+/@(-?\d+\.?\d*),(-?\d+\.?\d*)');
      match = pattern3.firstMatch(url);

      if (match != null) {
        final coords = {
          'lat': double.parse(match.group(1)!),
          'lng': double.parse(match.group(2)!),
        };
        debugPrint('✅ Coordinates extracted (pattern /place/): $coords');
        return coords;
      }

      // Pattern 4: ll= parameter
      RegExp pattern4 = RegExp(r'll=(-?\d+\.?\d*),(-?\d+\.?\d*)');
      match = pattern4.firstMatch(url);

      if (match != null) {
        final coords = {
          'lat': double.parse(match.group(1)!),
          'lng': double.parse(match.group(2)!),
        };
        debugPrint('✅ Coordinates extracted (pattern ll=): $coords');
        return coords;
      }

      debugPrint('❌ Could not extract coordinates from URL: $url');
      return null;
    } catch (e) {
      debugPrint('❌ Error extracting coordinates from URL: $e');
      return null;
    }
  }
}
