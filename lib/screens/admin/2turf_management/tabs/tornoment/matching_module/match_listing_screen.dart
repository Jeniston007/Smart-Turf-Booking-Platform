// ignore_for_file: library_private_types_in_public_api, use_build_context_synchronously

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/match_add_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/live_score_matchs.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/match_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MatchTemplateListScreen extends StatelessWidget {
  final String turfId;
  final MatchTemplateService matchService;
  final String tourId;
  final String uid;
  const MatchTemplateListScreen(
      {super.key,
      required this.turfId,
      required this.matchService,
      required this.tourId,
      required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<MatchTemplate>>(
        stream: matchService.getMatchTemplatesStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No matches available'));
          }

          List<MatchTemplate> matches = snapshot.data!;
          return ListView.builder(
            itemCount: matches.length,
            itemBuilder: (context, index) {
              MatchTemplate match = matches[index];
              return ListTile(
                onTap: () async {
                  DocumentSnapshot tourSnapshot = await FirebaseFirestore
                      .instance
                      .collection('Tournaments')
                      .doc(tourId)
                      .get();

                  bool isStarted = tourSnapshot['is_started'] ?? false;

                  if (!isStarted) {
                    // Show Snackbar using ScaffoldMessenger
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            "Move to details tab and start the tournament"),
                        backgroundColor: Colors.red,
                        duration: Duration(seconds: 3),
                      ),
                    );
                  } else {
                    // Navigate to ViewMatchsScreen if the tournament has started
                    Get.to(() => ViewMatchsScreen(
                          matchId: match.id,
                          tourId: tourId,
                          uid: uid,
                          match: match,
                        ));
                  }
                },
                title: Text(
                    '${match.matchName} ${match.isEnded && match.isStarted ? '/ Ended' : ''}${match.isStarted && !match.isEnded ? '/ Started' : ''}'),
                subtitle: Text(
                    "${match.teamOnename} vs ${match.teamTwoname} ${match.isEnded ? '/ Winner:${match.winner}' : ''}"),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!match.isStarted)
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () =>
                            Get.to(() => MatchTemplateAddUpdateScreen(
                                  tourid: tourId,
                                  matchService: matchService,
                                  matchTemplate: match,
                                )),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text("Delete Match"),
                            content: const Text(
                                "Are you sure you want to delete this match?"),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(context), // Close dialog
                                child: const Text("Cancel"),
                              ),
                              TextButton(
                                onPressed: () {
                                  matchService.deleteMatchTemplate(match.id);
                                  Navigator.pop(context);
                                },
                                child: const Text("Delete",
                                    style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButtonWithHover(
          tourId: tourId, matchService: matchService),
    );
  }
}

class FloatingActionButtonWithHover extends StatefulWidget {
  final String tourId;
  final dynamic matchService;

  const FloatingActionButtonWithHover(
      {super.key, required this.tourId, required this.matchService});

  @override
  _FloatingActionButtonWithHoverState createState() =>
      _FloatingActionButtonWithHoverState();
}

class _FloatingActionButtonWithHoverState
    extends State<FloatingActionButtonWithHover> {
  bool isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => isHovered = true),
      onExit: (_) => setState(() => isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: isHovered ? 150 : 56,
        height: 56,
        child: FloatingActionButton.extended(
          backgroundColor: Colors.blue,
          label: isHovered
              ? const Row(
                  children: [
                    AnimatedRotationWidget(),
                    SizedBox(width: 8),
                    Text("Add", style: TextStyle(fontSize: 16)),
                  ],
                )
              : const Icon(Icons.add),
          onPressed: () => Get.to(() => MatchTemplateAddUpdateScreen(
                tourid: widget.tourId,
                matchService: widget.matchService,
              )),
        ),
      ),
    );
  }
}

class AnimatedRotationWidget extends StatefulWidget {
  const AnimatedRotationWidget({super.key});

  @override
  _AnimatedRotationWidgetState createState() => _AnimatedRotationWidgetState();
}

class _AnimatedRotationWidgetState extends State<AnimatedRotationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller.drive(Tween(begin: 0.0, end: 0.5)),
      child: const Icon(Icons.add, size: 24),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
