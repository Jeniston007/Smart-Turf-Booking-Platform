import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/user/location_getting/service_handler/location_getting_service.dart';
import 'package:flutter/material.dart';

class GPSDistrictScreen extends StatefulWidget {
  const GPSDistrictScreen({Key? key}) : super(key: key);

  @override
  State<GPSDistrictScreen> createState() => _GPSDistrictScreenState();
}

class _GPSDistrictScreenState extends State<GPSDistrictScreen> {
  String district = "Fetching your district...";
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchDistrict();
  }

  Future<void> fetchDistrict() async {
    final locationService = GPSLocationService();
    final result = await locationService.getUserDistrictFromGPS(context);

    setState(() {
      district = result ?? "Unable to fetch district.";
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your District')),
      body: Center(
        child: _isLoading
            ? const LoadingProgressIndicator()
            : Text(
                'District: $district',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
      ),
    );
  }
}
