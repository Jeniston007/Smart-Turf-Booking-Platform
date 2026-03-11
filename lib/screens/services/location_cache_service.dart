import 'package:geolocator/geolocator.dart';

class LocationCacheService {
  static final LocationCacheService _instance = LocationCacheService._internal();
  factory LocationCacheService() => _instance;
  LocationCacheService._internal();

  Position? _cachedUserPosition;
  String? _cachedDistrict;
  DateTime? _lastLocationFetchTime;
  
  static const Duration cacheDuration = Duration(minutes: 30); // Cache for 30 minutes

  Position? get cachedUserPosition => _cachedUserPosition;
  String? get cachedDistrict => _cachedDistrict;

  bool get shouldFetchLocation {
    return _cachedUserPosition == null || 
           _lastLocationFetchTime == null ||
           DateTime.now().difference(_lastLocationFetchTime!) > cacheDuration;
  }

  void cacheLocation(Position position, String district) {
    _cachedUserPosition = position;
    _cachedDistrict = district;
    _lastLocationFetchTime = DateTime.now();
  }

  void clearCache() {
    _cachedUserPosition = null;
    _cachedDistrict = null;
    _lastLocationFetchTime = null;
  }
}