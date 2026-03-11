import 'package:turf/screens/owner/owner_screens.dart/booking_screen.dart'
    as owner_booking;
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  bool _isLoading = true;
  List<DocumentSnapshot> _turfs = [];
  String? _selectedTurfId;

  @override
  void initState() {
    super.initState();
    _fetchAssignedTurfs();
  }

  Future<void> _fetchAssignedTurfs() async {
    setState(() {
      _isLoading = true;
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      setState(() {
        _turfs = [];
        _isLoading = false;
      });
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('Turfs')
          .where('manager_ids', arrayContains: user.email)
          .get();

      setState(() {
        _turfs = snapshot.docs;
        if (_turfs.isNotEmpty) {
          _selectedTurfId = _turfs.first.id;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _turfs = [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_turfs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'You are not assigned to any turf yet.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }

    return Column(
      children: [
        if (_turfs.length > 1)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedTurfId,
              items: _turfs
                  .map((d) => DropdownMenuItem(
                        value: d.id,
                        child: Text(
                            (d.data() as Map<String, dynamic>)['name'] ?? d.id),
                      ))
                  .toList(),
              onChanged: (val) {
                setState(() {
                  _selectedTurfId = val;
                });
              },
              decoration: const InputDecoration(labelText: 'Select Turf'),
            ),
          ),
        Expanded(
          child: _selectedTurfId != null
              ? Builder(builder: (context) {
                  final selectedDoc =
                      _turfs.firstWhere((d) => d.id == _selectedTurfId);
                  final turf = TurfTemplate.fromFirestore(selectedDoc);
                  return owner_booking.OwnerBookingScreen(turf: turf);
                })
              : const Center(child: Text('No turf selected')),
        ),
      ],
    );
  }
}
