// ignore_for_file: use_build_context_synchronously, library_private_types_in_public_api, avoid_print
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CityDropdown extends StatefulWidget {
  const CityDropdown({super.key});

  @override
  _CityDropdownState createState() => _CityDropdownState();
}

class _CityDropdownState extends State<CityDropdown> {
  String? selectedCity;
  List<String> cities = [];
  final TextEditingController _cityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchCities();
  }

  // --- START Sentence Case Helper ---
  String _toSentenceCase(String text) {
    if (text.isEmpty) return text;
    final lower = text.toLowerCase().trim();
    if (lower.isEmpty) return lower;
    return lower[0].toUpperCase() + lower.substring(1);
  }
  // --- END Sentence Case Helper ---

  // Fetch cities from Firestore
  Future<void> fetchCities() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('Company')
          .doc('city') // Replace with your document ID
          .get();

      setState(() {
        // Normalize cities to Sentence Case when loading from Firestore
        cities = List<String>.from(doc['citys'] ?? [])
            .map((c) => _toSentenceCase(c))
            .toList();
      });
    } catch (e) {
      print("Error fetching cities: $e");
    }
  }

  // Add a new city to Firestore
  Future<void> addCity(String cityName) async {
    // Apply Sentence Case to the city name
    final formattedCity = _toSentenceCase(cityName);

    try {
      DocumentReference docRef = FirebaseFirestore.instance
          .collection('Company')
          .doc('city'); // Replace with your document ID

      DocumentSnapshot snapshot = await docRef.get();

      if (snapshot.exists) {
        List<dynamic> existingCities = snapshot['citys'] ?? [];

        // Check if the city (case-insensitively) already exists
        bool cityExists = existingCities
            .map((city) => city.toString().toLowerCase())
            .contains(formattedCity.toLowerCase());

        if (cityExists) {
          // City exists, no action needed besides maybe a warning
          print("City already exists: $formattedCity");
          Navigator.pop(context);
          return;
        }
      }

      await docRef.update({
        'citys': FieldValue.arrayUnion([formattedCity]), // Save capitalized name
      });

      // Update UI
      setState(() {
        cities.add(formattedCity);
      });

      Navigator.pop(context); // Close the dialog
    } catch (e) {
      print("Error adding city: $e");
    }
  }

  // Show the Add City dialog
  void showAddCityDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Add City"),
          content: TextField(
            controller: _cityController,
            decoration: const InputDecoration(hintText: "Enter city name"),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close the dialog
              },
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                if (_cityController.text.isNotEmpty) {
                  addCity(_cityController.text.trim());
                  _cityController.clear();
                }
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: MediaQuery.sizeOf(context).width - 90,
          child: DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: "Select City"),
            initialValue: selectedCity,
            items: cities
                .map((city) => DropdownMenuItem(
              value: city,
              child: Text(city),
            ))
                .toList(),
            onChanged: (value) {
              setState(() {
                selectedCity = value;
              });
            },
          ),
        ),
        const SizedBox(height: 16),
        IconButton(
          onPressed: showAddCityDialog,
          icon: const Icon(Icons.add),
          // label: Text("Add City"),
        ),
      ],
    );
  }
}