import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/review_template.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PlayerReviewListScreen extends StatefulWidget {
  const PlayerReviewListScreen({super.key});

  @override
  State<PlayerReviewListScreen> createState() => _PlayerReviewListScreenState();
}

class _PlayerReviewListScreenState extends State<PlayerReviewListScreen> {
  /// Get the current user's docId using their email
  Future<String?> getCurrentUserDocId() async {
    String? currentUserEmail = FirebaseAuth.instance.currentUser?.email;
    if (currentUserEmail == null) return null;

    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('Users') // Change if your collection name is different
        .where('email', isEqualTo: currentUserEmail)
        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      return querySnapshot.docs.first.id; // Get user document ID
    }
    return null;
  }

  /// Fetch reviews where the current user's docId is present in the userDocids array
  Future<List<Review>> fetchUserReviews() async {
    String? currentUserDocId = await getCurrentUserDocId();
    if (currentUserDocId == null) return [];

    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('Reviews')
        .where('user_docids', arrayContains: currentUserDocId)
        .get();

    return querySnapshot.docs
        .map(
            (doc) => Review.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  /// Fetch Tournament Name using tourId
  Future<String> getTournamentName(String tourId) async {
    DocumentSnapshot docSnapshot = await FirebaseFirestore.instance
        .collection('Tournaments')
        .doc(tourId)
        .get();

    return docSnapshot.exists
        ? docSnapshot['tour_name'] ?? 'Unknown Tournament'
        : 'Unknown Tournament';
  }

  /// Fetch Match Name using matchId
  Future<String> getMatchName(String matchId, String tourid) async {
    DocumentSnapshot docSnapshot = await FirebaseFirestore.instance
        .collection('Tournaments')
        .doc(tourid)
        .collection('Matches')
        .doc(matchId)
        .get();

    return docSnapshot.exists
        ? docSnapshot['match_name'] ?? 'Unknown Match'
        : 'Unknown Match';
  }

  /// Get the player's team rating based on their userDocId
  Future<double> getPlayerTeamRating() async {
    String? currentUserDocId = await getCurrentUserDocId(); // Get userDocid
    if (currentUserDocId == null) return 0.0;

    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('Reviews')
        .where('user_docids',
            arrayContains: currentUserDocId) // Filter by player
        .get();

    if (querySnapshot.docs.isEmpty) return 0.0; // No reviews for this player

    double totalRating = 0;
    int reviewCount = querySnapshot.docs.length;

    for (var doc in querySnapshot.docs) {
      totalRating += (doc['rating'] ?? 0).toDouble();
    }

    return totalRating / reviewCount; // Compute average rating
  }

  /// Generate Star Icons for Ratings
  Widget buildStarRating(int rating) {
    return Row(
      children: List.generate(5, (index) {
        return Icon(
          index < rating
              ? Icons.star
              : Icons.star_border, // Filled star or empty star
          color: Colors.amber,
          size: 18,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ConnectivityResult>(
      stream: NetworkHelper.connectivityStream.map(
          (list) => list.isNotEmpty ? list.first : ConnectivityResult.none),
      builder: (context, connectivitySnapshot) {
        final isOnline = connectivitySnapshot.data != ConnectivityResult.none;

        if (!isOnline) {
          return _buildOfflineUI();
        }

        return _buildPageScreenUI(context);
      },
    );
  }

  Widget _buildOfflineUI() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NoWifiIcon(
                size: 150,
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 20),
            Text(
              'No Internet Connection',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.tertiary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                foregroundColor: Theme.of(context).colorScheme.onTertiary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () async {
                final result = await Connectivity().checkConnectivity();
                if (result != ConnectivityResult.none) {
                  setState(() {});
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButtonWidget(),
        title: Text(
          'My Reviews',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(
            height: 30,
          ),

          // Player's Team Rating Section
          FutureBuilder<double>(
            future: getPlayerTeamRating(), // Get only player's rating
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: LoadingProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data == 0.0) {
                return Center(
                    child: Text("No reviews for your team yet.",
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        )));
              }

              double avgRating = snapshot.data!;
              return Card(
                margin: const EdgeInsets.all(10),
                color: Theme.of(context).colorScheme.surfaceContainer,
                child: ListTile(
                  title: Text("Your's Average Rating",
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      )),
                  subtitle: Row(
                    children: [
                      buildStarRating(
                          avgRating.round()), // Display half/full stars
                      const SizedBox(width: 5),
                      Text("(${avgRating.toStringAsFixed(1)})",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          )),
                    ],
                  ),
                ),
              );
            },
          ),

          // Listing Player Reviews with FutureBuilder
          Expanded(
            child: FutureBuilder<List<Review>>(
              future: fetchUserReviews(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: LoadingProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                      child: Text("Error: ${snapshot.error}",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          )));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                      child: Text("No reviews found.",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          )));
                }

                List<Review> reviews = snapshot.data!;

                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: reviews.length,
                  itemBuilder: (context, index) {
                    Review review = reviews[index];

                    return FutureBuilder<String>(
                      future: Future.wait([
                        getTournamentName(review.tourId),
                        getMatchName(review.matchId, review.tourId),
                      ]).then((values) => "${values[0]} - ${values[1]}"),
                      builder: (context, tourMatchSnapshot) {
                        if (tourMatchSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: LoadingProgressIndicator());
                        }

                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              spacing: 5,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Tournament & Match Name
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                        tourMatchSnapshot.data ??
                                            'Tournament - Match Name',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        )),

                                    // Star Rating
                                    Row(
                                      children: [
                                        buildStarRating(
                                            review.rating), // Star Rating
                                        const SizedBox(width: 5),
                                        Text("(${review.rating}/5)",
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            )),
                                      ],
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 5),

                                // Review Text
                                Text(review.reviewText,
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    )),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6.0,
                                  runSpacing: 6.0,
                                  children: [
                                    // Show only first 3 users
                                    ...review.tags.take(3).map((name) {
                                      return Chip(
                                        label: Text(name),
                                        backgroundColor: Theme.of(context)
                                            .colorScheme
                                            .surfaceContainer,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      );
                                    }),

                                    // Show "+X" Chip if more users exist, with onTap to show Bottom Sheet
                                    if (review.tags.length > 3)
                                      GestureDetector(
                                        onTap: () => showAllPlayersBottomSheet(
                                            context, review.tags),
                                        child: Chip(
                                          label: Text(
                                              "+${review.tags.length - 3}"),
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .secondaryContainer,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),

                                // Timestamp
                                Align(
                                  alignment: Alignment.bottomRight,
                                  child: Text(
                                    review.timestamp
                                        .toDate()
                                        .toString()
                                        .split(' ')[0],
                                    style: CustomTextStyle.bodySmall(context)
                                        .copyWith(color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void showAllPlayersBottomSheet(
      BuildContext context, List<String> allPlayers) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "All Players",
                style: CustomTextStyle.headlineSmall(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: allPlayers.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      leading: const Icon(Icons.person, color: Colors.blueGrey),
                      title: Text(
                        allPlayers[index],
                        style: CustomTextStyle.bodyLarge(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
