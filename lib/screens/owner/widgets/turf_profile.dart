import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TurfProfile extends StatelessWidget {
  const TurfProfile({super.key, required this.turfId});

  final String turfId;

  Future<TurfTemplate> turfData(String turfId) async {
    final turfRef = FirebaseFirestore.instance.collection('Turfs').doc(turfId);
    final turfSnapshot = await turfRef.get();
    // if (!turfSnapshot.exists) {
    //   throw Exception('Turf not found');
    // }
    return TurfTemplate.fromFirestore(turfSnapshot);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: turfData(turfId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: LoadingProgressIndicator());
        }
        final turf = snapshot.data;
        if (turf == null) {
          return const Center(child: Text('Turf not found'));
        }
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: MediaQuery.sizeOf(context).width * 0.02,
            children: [
              Text(turf.name,
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Colors.white,
                  )),
              SizedBox(
                height: 35,
                width: 35,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    turf.selectedImages[0],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.error),
                      );
                    },
                  ),
                ),
              )
            ],
          ),
        );
      },
    );
  }
}
