import 'dart:ui';

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/user/reviews/add_review_screen.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../theme/app_text_theme.dart';
import 'image_preview_screen.dart';

class TurfReviewScreen extends StatefulWidget {
  final String turfId;
  // final String currentUserName;
  const TurfReviewScreen({
    super.key,
    required this.turfId,
    // required this.currentUserName
  });

  @override
  _TurfReviewScreenState createState() => _TurfReviewScreenState();
}

class _TurfReviewScreenState extends State<TurfReviewScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            Get.to(() => AddReviewScreen(turfId: widget.turfId));
          },
          child: Icon(
            Icons.rate_review,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        appBar: AppBar(
          title: const Text(
            'Turf Reviews',
          ),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection("Review")
              .where("turf_id", isEqualTo: widget.turfId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: LoadingProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Center(child: Text("Error fetching reviews"));
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(
                child: Text(
                  "No reviews yet. Be the first to review!",
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              );
            }

            var reviews = snapshot.data!.docs;

            return Padding(
              padding: const EdgeInsets.all(10),
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: Column(
                  children: reviews.map((review) {
                    var reviewData = review.data() as Map<String, dynamic>;
                    String reviewText =
                        reviewData["reviews"] ?? "No review available";
                    double rating = (reviewData["rating_star"] ?? 0).toDouble();
                    List<dynamic> images = reviewData["images"] ?? [];
                    String userId = reviewData["user_id"] ?? "";
                    Timestamp timestamp =
                        reviewData["timestamp"] ?? Timestamp.now();

                    return FutureBuilder<DocumentSnapshot>(
                      future: _firestore.collection("Users").doc(userId).get(),
                      builder: (context, userSnapshot) {
                        String userName = "Anonymous";
                        String profilePicUrl = "";

                        if (userSnapshot.hasData && userSnapshot.data!.exists) {
                          var userData =
                              userSnapshot.data!.data() as Map<String, dynamic>;
                          userName =
                              userData["name"]?.toString() ?? "Anonymous";
                          profilePicUrl =
                              userData["profile_pic_Url"]?.toString() ?? "";
                        }

                        return ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: BackdropFilter(
                            filter:
                                ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                color: ThemeHandler.aprimaryColorWithAlpha(
                                    context),
                              ),
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                          backgroundImage:
                                              profilePicUrl.isNotEmpty
                                                  ? NetworkImage(profilePicUrl)
                                                  : null,
                                          child: profilePicUrl.isEmpty
                                              ? Text(
                                                  userName.isNotEmpty
                                                      ? userName[0]
                                                          .toUpperCase()
                                                      : '?',
                                                  style: CustomTextStyle
                                                          .bodyMedium(context)
                                                      .copyWith(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onPrimary,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 10),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              userName,
                                              style: CustomTextStyle.bodyMedium(
                                                      context)
                                                  .copyWith(
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onSurface,
                                                      fontWeight:
                                                          FontWeight.bold),
                                            ),
                                            Text(
                                              _formatTimestamp(timestamp),
                                              style: CustomTextStyle.bodySmall(
                                                      context)
                                                  .copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                        Text(
                                          "⭐ $rating",
                                          style: CustomTextStyle.bodyMedium(
                                                  context)
                                              .copyWith(color: Colors.amber),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.bottomLeft,
                                      child: Text(
                                        reviewText,
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                      ),
                                    ),
                                    if (images.isNotEmpty)
                                      SizedBox(
                                        height:
                                            MediaQuery.of(context).size.height *
                                                0.1,
                                        child: SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            children: images.map((img) {
                                              return Padding(
                                                padding:
                                                    const EdgeInsets.all(4.0),
                                                child: GestureDetector(
                                                  onTap: () {
                                                    List<String> imageUrls =
                                                        images
                                                            .map((e) =>
                                                                e.toString())
                                                            .toList();
                                                    Get.to(() =>
                                                        ImagePreviewScreen(
                                                            images: imageUrls,
                                                            initialIndex: images
                                                                .indexOf(img)));
                                                  },
                                                  child: Hero(
                                                    tag: img,
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                      child: Image.network(
                                                        img.toString(),
                                                        width: MediaQuery.of(
                                                                    context)
                                                                .size
                                                                .width *
                                                            0.3,
                                                        height: MediaQuery.of(
                                                                    context)
                                                                .size
                                                                .height *
                                                            0.1,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ));
  }
}

String _formatTimestamp(Timestamp timestamp) {
  DateTime dateTime = timestamp.toDate();
  String period = dateTime.hour >= 12 ? 'PM' : 'AM';
  int hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
  String minute = dateTime.minute.toString().padLeft(2, '0');
  return "${dateTime.day}/${dateTime.month}/${dateTime.year} $hour:$minute $period";
}
