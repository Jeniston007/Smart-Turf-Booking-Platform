import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/review_template.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ListingReviewScreen extends StatefulWidget {
  final String tourId;
  const ListingReviewScreen({super.key, required this.tourId});

  @override
  State<ListingReviewScreen> createState() => _ListingReviewScreenState();
}

class _ListingReviewScreenState extends State<ListingReviewScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<QuerySnapshot> _fetchReviews() {
    return _firestore
        .collection('Reviews')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _fetchReviews(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("No reviews available."));
        }

        // Filter reviews where tour_id matches widget.tourId
        List<DocumentSnapshot> filteredReviews = snapshot.data!.docs
            .where((doc) => doc['tour_id'] == widget.tourId)
            .toList();

        if (filteredReviews.isEmpty) {
          return const Center(
              child: Text("No reviews available for this tournament."));
        }

        return ListView.builder(
          itemCount: filteredReviews.length,
          itemBuilder: (context, index) {
            var reviewData =
                filteredReviews[index].data() as Map<String, dynamic>?;

            if (reviewData == null)
              return const SizedBox.shrink(); // Null check

            Review review =
                Review.fromMap(reviewData, filteredReviews[index].id);
            return ReviewCard(reviewData: review);
          },
        );
      },
    );
  }
}

class ReviewCard extends StatelessWidget {
  final Review reviewData;

  const ReviewCard({super.key, required this.reviewData});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Stack(
        children: [
          Align(
              alignment: Alignment.topRight,
              child: IconButton(
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('Reviews')
                        .doc(reviewData.id)
                        .delete();
                  },
                  icon: const Icon(
                    Icons.delete,
                    color: Colors.red,
                  ))),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow("Match", reviewData.matchName),
                _buildDetailRow("Review for",
                    reviewData.entityType == 'teams' ? 'Team' : 'Player'),
                _buildDetailRow("Review", reviewData.reviewText),
                reviewData.rating == 0
                    ? _buildDetailRow("Review", "no Rating")
                    : _buildRatingRow("Rating", reviewData.rating),
                if (reviewData.tags.isNotEmpty)
                  _buildDetailRow(
                      "Highlight players", reviewData.tags.join(', ')),
                _buildDetailRow(
                  "Date",
                  DateFormat('dd/MM/yyyy HH:mm')
                      .format(reviewData.timestamp.toDate()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
              child: Text(value, overflow: TextOverflow.ellipsis, maxLines: 2)),
        ],
      ),
    );
  }

  Widget _buildRatingRow(String label, int rating) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Row(
            children: List.generate(
              rating,
              (index) => const Icon(Icons.star, color: Colors.amber, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
