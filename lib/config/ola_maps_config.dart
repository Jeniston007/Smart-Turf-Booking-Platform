/// Ola Maps Configuration
///
/// IMPORTANT: Replace the API key below with your actual Ola Maps API key
/// Get your API key from: https://cloud.olakrutrim.com/
///
/// Steps to configure:
/// 1. Sign up at https://cloud.olakrutrim.com/
/// 2. Create a new project
/// 3. Generate API credentials
/// 4. Replace 'YOUR_OLA_MAPS_API_KEY' below with your actual key
/// 5. NEVER commit your actual API key to version control

class OlaMapsConfig {
  /// Project ID
  static const String projectId = '7bd73e47-5f5d-4303-95ae-435ee918f6ff';

  /// Ola Maps API Key
  static const String apiKey = 'LKFzEittf8jOpTyG7mCIHonizpuJ9q84b76reivs';

  /// OAuth 2.0 Credentials
  static const String clientId = '7bd73e47-5f5d-4303-95ae-435ee918f6ff';
  static const String clientSecret = '36e7f8c7e4a84760b3dcdc9cd35929f2';

  /// Base URL for Ola Maps API
  static const String baseUrl = 'https://api.olamaps.io';

  /// Check if API key is configured
  static bool get isConfigured =>
      apiKey != 'YOUR_OLA_MAPS_API_KEY' && apiKey.isNotEmpty;

  /// Geocoding endpoints
  static String get geocodeUrl => '$baseUrl/places/v1/geocode';
  static String get reverseGeocodeUrl => '$baseUrl/places/v1/reverse-geocode';
  static String get distanceMatrixUrl => '$baseUrl/routing/v1/distanceMatrix';
}
