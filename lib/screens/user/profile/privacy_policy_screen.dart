import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserPrivacyPolicyScreen extends StatelessWidget {
  final String docId = "XECpUeXcHe9lg5bkipFK";

  const UserPrivacyPolicyScreen({super.key}); // Specific Document ID

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('Company')
            .doc(docId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: LoadingProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Company data not found."));
          }

          var companyData = snapshot.data!.data() as Map<String, dynamic>;

          return Container(
            decoration: BoxDecoration(gradient: scaffoldGradient(context)),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 50),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      children: [
                        BackButtonWidget(
                            color: Theme.of(context).colorScheme.onSurface),
                        const SizedBox(width: 10),
                        Text(
                          'Privacy Policy',
                          style: CustomTextStyle.titleMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 30,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      "${companyData['privacyPolicy_url']}",
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 350,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
