import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class GPSLocationService {
  Future<String?> getUserDistrictFromGPS(BuildContext context) async {
    try {
      // Step 1: Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      debugPrint("Initial permission: $permission");

      if (permission == LocationPermission.denied) {
        debugPrint("Requesting permission...");
        permission = await Geolocator.requestPermission();
        debugPrint("New permission: $permission");
      }

      if (permission == LocationPermission.deniedForever) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Permission Required"),
            content: const Text(
                "Please enable location permission in app settings and restart app."),
            actions: [
              TextButton(
                onPressed: () {
                  Geolocator.openAppSettings();
                  Navigator.pop(ctx);
                },
                child: const Text("Open Settings "),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
            ],
          ),
        );
        return "Permission denied forever";
      }

      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        debugPrint("Permission not granted.");
        return "Location permission not granted";
      }

      // Step 2: Get current position
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      debugPrint(
          "Got position: lat=${position.latitude}, lon=${position.longitude}");

      // Step 3: Reverse geocode
      List<Placemark> placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);
      debugPrint("Placemark result: $placemarks");

      if (placemarks.isNotEmpty) {
        final Placemark place = placemarks.first;
        List<String> localities = placemarks
          .map((place) => place.locality ?? '')
          .where((locality) => locality.isNotEmpty)
          .toList();
        debugPrint('localities: $localities');
        String? district = localities.last;

        if (district.isEmpty) {
          district = place.locality?.trim();
          debugPrint("Fallback to locality: $district");
        } else {
          debugPrint("District from subAdministrativeArea: $district");
        }

        return district ?? "District not found";
      }
    } catch (e, stacktrace) {
      debugPrint("Error in getUserDistrictFromGPS: $e");
      debugPrint("Stacktrace: $stacktrace");
      return "District not found";
    }
    return null;
  }
}
