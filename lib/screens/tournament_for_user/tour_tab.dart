import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/tournament_for_user/mytour_list_screen.dart';
import 'package:turf/screens/tournament_for_user/tour_list_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class TournamentTabScreen extends StatefulWidget {
  const TournamentTabScreen({super.key});

  @override
  State<TournamentTabScreen> createState() => _TournamentTabScreenState();
}

class _TournamentTabScreenState extends State<TournamentTabScreen> {
  String? _docid;
  bool _isLoading = true;
  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _fetchUserDocId();
  }

  Future<void> _fetchUserDocId() async {
    if (user == null) return;

    try {
      QuerySnapshot userSnapshot = await FirebaseFirestore.instance
          .collection(
              'Users') // Ensure this matches your actual collection name
          .where('email', isEqualTo: user!.email)
          .limit(1)
          .get();

      if (userSnapshot.docs.isNotEmpty) {
        setState(() {
          _docid = userSnapshot.docs.first.id;
        });
      }
    } catch (e) {
      print("Error getting user docId: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: const TabBar(
            labelColor: AppColors.white,
            unselectedLabelColor: Colors.black,
            labelPadding: EdgeInsets.symmetric(vertical: 1),
            indicatorWeight: 4,
            tabs: [
              Tab(text: "Events"),
              Tab(text: "My Events"),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: LoadingProgressIndicator())
            : TabBarView(
                children: [
                  EventList(),
                  MyEventsScreen(
                    userId: _docid ?? '',
                    userEmail: user!.email ?? '',
                  ),
                ],
              ),
      ),
    );
  }
}
