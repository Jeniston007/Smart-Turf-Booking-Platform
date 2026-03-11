import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/review_module/review_controller.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/review_template.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/tour_services/review_service.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddReviewScreen extends StatefulWidget {
  final String tourId;
  final String matchId;
  final MatchTemplate match;
  const AddReviewScreen(
      {super.key,
      required this.tourId,
      required this.matchId,
      required this.match});

  @override
  _AddReviewScreenState createState() => _AddReviewScreenState();
}

class _AddReviewScreenState extends State<AddReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _reviewController = TextEditingController();
  late TextEditingController _reviewMatchNameController;
  final double _rating = 1.0;
  List<Map<String, dynamic>> selectedTags =
      []; // Store selected player IDs for tagging

  final ReviewService _reviewService = ReviewService();
  late ReviewController _reviewControllerGetX;

  @override
  void initState() {
    super.initState();
    _reviewMatchNameController =
        TextEditingController(text: widget.match.matchName);
    _reviewControllerGetX = Get.put(
      ReviewController(tourId: widget.tourId, matchId: widget.matchId),
    );
    _reviewControllerGetX
        .getAllPlayersForSelectedTeam(widget.match.teamOnename);
  }

  void _submitReview() async {
    if (_formKey.currentState!.validate()) {
      if (_reviewControllerGetX.entityType.value == 'teams' &&
          selectedTags.isEmpty) {
        Get.snackbar("Error", "Please select at least one player.");
        return;
      }

      Review newReview = Review(
        matchId: widget.matchId,
        tourId: widget.tourId,
        matchName: widget.match.matchName,
        entityId: _reviewControllerGetX.entityId.value,
        entityType: _reviewControllerGetX.entityType.value,
        reviewText: _reviewController.text,
        rating: countOfStar(),
        tags: _reviewControllerGetX.entityType.value == 'teams'
            ? selectedTags
                .map<String>((item) => item['name'] as String)
                .toList()
            : [
                _reviewControllerGetX.entities.firstWhere(
                  (e) => e['id'] == _reviewControllerGetX.entityId.value,
                  orElse: () => {'name': ''},
                )['name'] as String
              ],
        timestamp: Timestamp.now(),
        userDocids: _reviewControllerGetX.entityType.value == 'players'
            ? [
                _reviewControllerGetX.entities.firstWhere(
                  (e) => e['id'] == _reviewControllerGetX.entityId.value,
                  orElse: () => {'user_id': ''},
                )['user_id'] as String
              ]
            : selectedTags
                .map<String>((item) => item['user_id'] as String)
                .toList(),
      );

      await _reviewService.addReview(newReview);
      Get.back();
    }
  }

  List<bool> starManager = [
    false,
    false,
    false,
    false,
    false,
  ];
  void maintainStars(int index) {
    setState(() {
      for (var i = 0; i < starManager.length; i++) {
        starManager[i] = i <= index;
      }
    });
  }

  int countOfStar() {
    int count = 0;
    for (var i = 0; i < starManager.length; i++) {
      if (starManager[i]) count++;
    }
    return count;
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Add Review for ${widget.match.matchName} ')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 200,
                    child: TextFormField(
                      enabled: false,
                      controller: _reviewMatchNameController,
                      readOnly: true,
                      decoration:
                          const InputDecoration(labelText: 'Match Name'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Entity Type Selection (Teams or Players)
              Obx(() => DropdownButtonFormField<String>(
                    initialValue: _reviewControllerGetX.entityType.value,
                    items: ['teams', 'players'].map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type.toUpperCase()),
                      );
                    }).toList(),
                    onChanged: (value) {
                      _reviewControllerGetX.setEntityType(value!);
                      setState(() {
                        selectedTags.clear(); // Reset selected tags
                      });
                    },
                    decoration: const InputDecoration(labelText: 'Review For'),
                  )),

              const SizedBox(height: 10),

              // Entity Selection (Team/Player)
              Obx(() => DropdownButtonFormField<String>(
                    initialValue: _reviewControllerGetX.entityId.value.isNotEmpty
                        ? _reviewControllerGetX.entityId.value
                        : null,
                    items: _reviewControllerGetX.entities.map((entity) {
                      return DropdownMenuItem(
                        value: entity['id'],
                        child: Text(
                            '${_reviewControllerGetX.entityType.value == 'players' ? '${entity['name']} Belongs to-${entity['from_team']}' : entity['name']}'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      _reviewControllerGetX.entityId.value = value!;
                      if (_reviewControllerGetX.entityType.value == 'teams') {
                        _reviewControllerGetX
                            .getAllPlayersForSelectedTeam(value);
                      }
                    },
                    decoration:
                        const InputDecoration(labelText: 'Select Entity'),
                  )),

              const SizedBox(height: 10),

              // Review Text
              TextFormField(
                controller: _reviewController,
                decoration: const InputDecoration(labelText: 'Review Text'),
                maxLines: 3,
                validator: (value) =>
                    value!.isEmpty ? 'Enter review text' : null,
              ),

              const SizedBox(height: 10),

              // Rating Slider
              Row(
                children: [
                  const Text(
                    "Rating=>",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Wrap(
                      spacing: 8.0, // Adds space between stars
                      children: List.generate(
                        starManager.length,
                        (index) => IconButton(
                          onPressed: () => maintainStars(index),
                          icon: Icon(
                            starManager[index]
                                ? Icons.star
                                : Icons.star_border, // Change icon
                            color: starManager[index]
                                ? Colors.amber
                                : Colors.grey, // Change color
                            size: 40,
                          ),
                        ),
                      ))
                ],
              ),

              const SizedBox(height: 10),

              // Select Players (Only if entityType is "teams")
              if (_reviewControllerGetX.entityType.value == 'teams') ...[
                const Text(
                  "Select Players (Required for Team Reviews)",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 10),
                Obx(() {
                  List<Map<String, dynamic>> players =
                      _reviewControllerGetX.tagPlayersList;

                  return Wrap(
                    runSpacing: 15,
                    spacing: 10,
                    children: players.map((player) {
                      return ChoiceChip(
                        backgroundColor: Colors.blue.shade100,
                        selectedColor: Colors.blue.shade400,
                        label: Text(player['name']),
                        selected:
                            selectedTags.any((pl) => pl['id'] == player['id']),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              selectedTags.add(player);
                            } else {
                              selectedTags.removeWhere(
                                  (pl) => pl['id'] == player['id']);
                            }
                          });
                        },
                      );
                    }).toList(),
                  );
                }),
              ],

              const SizedBox(height: 20),

              // Submit Button
              GradientButton(
                onPressed: () {
                  _submitReview();
                },
                widget: const Text('Submit Review'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
