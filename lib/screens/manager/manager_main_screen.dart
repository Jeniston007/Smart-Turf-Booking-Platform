import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turf/screens/manager/booking_screen_tab.dart';
import 'package:turf/screens/manager/constants_screen.dart';
import 'package:turf/screens/manager/events_screen.dart';
import 'package:turf/screens/manager/manager_profile.dart';

class ManagerMainScreen extends StatefulWidget {
  const ManagerMainScreen({super.key});

  @override
  State<ManagerMainScreen> createState() => _ManagerMainScreenState();
}

class _ManagerMainScreenState extends State<ManagerMainScreen> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const BookingScreen(),
      const ConstantsScreen(),
      const EventsScreen(),
    ];
    _fetchAssignedTurfName();
  }

  String? _assignedTurfName;

  Future<void> _fetchAssignedTurfName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('Turfs')
          .where('manager_ids', arrayContains: user.email)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        setState(() {
          final data = snap.docs.first.data() as Map<String, dynamic>?;
          _assignedTurfName =
              data == null ? '' : (data['name']?.toString() ?? '');
        });
      }
    } catch (_) {}
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ManagerProfile()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Manager'),
            if (_assignedTurfName != null)
              Text(_assignedTurfName!, style: const TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: _openProfile,
          )
        ],
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month), label: 'Bookings'),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart), label: 'Constants'),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Events'),
        ],
      ),
    );
  }
}
