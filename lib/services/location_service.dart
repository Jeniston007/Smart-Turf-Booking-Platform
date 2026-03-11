import 'dart:async';
import 'dart:developer';

import 'package:geolocator/geolocator.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  Future<Position?> getCurrentLocation() async {
    try {
      log('Checking location service...');
      
      // Check if location service is enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        log('Location services are disabled');
        throw Exception('Location services are disabled');
      }

      log('Location service is enabled, checking permissions...');
      
      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        log('Location permission denied, requesting permission...');
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          log('Location permission denied after request');
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        log('Location permission permanently denied');
        throw Exception('Location permissions are permanently denied');
      }

      log('Getting current position...');
      
      // Get position with timeout
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        timeLimit: const Duration(seconds: 15),
      ).timeout(const Duration(seconds: 20), onTimeout: () {
        log('Location request timed out');
        throw TimeoutException('Location request timed out');
      });

    } catch (e) {
      log('Error getting location: $e');
      rethrow;
    }
  }

  Future<bool> checkLocationPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      return permission == LocationPermission.whileInUse || 
             permission == LocationPermission.always;
    } catch (e) {
      log('Error checking location permission: $e');
      return false;
    }
  }

  Future<bool> checkLocationService() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      log('Error checking location service: $e');
      return false;
    }
  }
}