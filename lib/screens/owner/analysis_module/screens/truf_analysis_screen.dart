// ignore_for_file: unused_element

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/owner/analysis_module/components/component_for_coupon.dart';
import 'package:turf/screens/owner/analysis_module/components/main_container_demo.dart';
import 'package:turf/screens/owner/analysis_module/controllers/analysis_turf_handler.dart';
import 'package:turf/screens/owner/owner_screens/owner_bookings_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:turf/screens/owner/analysis_module/screens/assign_manager_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TurfAnalysisScreen extends StatefulWidget {
  const TurfAnalysisScreen({super.key, required this.turfId});

  final String turfId;

  @override
  State<TurfAnalysisScreen> createState() => _TurfAnalysisScreenState();
}

class _TurfAnalysisScreenState extends State<TurfAnalysisScreen> {
  late TrufRevenueAndCustomerAnalysisController controller;
  Future<DocumentSnapshot?> getDocumentSnapshotFromId({
    required String collectionPath,
    required String docId,
  }) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection(collectionPath)
          .doc(docId)
          .get();

      if (snapshot.exists) {
        return snapshot;
      } else {
        print("Document with ID $docId does not exist in $collectionPath.");
        return null;
      }
    } catch (e) {
      print("Error getting document snapshot: $e");
      return null;
    }
  }

  // OwnerCouponHandlerController couponHandlerController =
  //     Get.put(OwnerCouponHandlerController());
  DocumentSnapshot? currentturfId;
  void fetchCouponById() async {
    DocumentSnapshot? snapshot = await getDocumentSnapshotFromId(
      collectionPath: "Turfs",
      docId: widget.turfId,
    );
    setState(() {
      currentturfId = snapshot;
    });
  }

  @override
  void initState() {
    super.initState();
    fetchCouponById();
    controller = Get.put(
        TrufRevenueAndCustomerAnalysisController(trufId: widget.turfId));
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
        backgroundColor: AppColors.tertiary3,
        leading: const BackButton(
          color: Colors.white,
        ),
        title: Text(
          "Turf Revenue & Customer Analysis",
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        return controller.isLoading.value || currentturfId == null
            ? const Center(child: LoadingProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(16.0),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const MainContainer(),
                      GradientButton(
                        onPressed: () {
                          Get.to(
                            () => MonthlyBookingReports(
                              turfId: widget.turfId,
                            ),
                          );
                        },
                        widget: const Text(
                          'Monthly Booking Reports',
                        ),
                      ),
                      const SizedBox(
                        height: 15,
                      ),
                      GradientButton(
                        onPressed: () {
                          Get.to(
                              () => AssignManagerScreen(turfId: widget.turfId));
                        },
                        widget: const Text('Assign a Manager'),
                      ),
                      const SizedBox(
                        height: 15,
                      ),
                      OwnerCouponCard(turfId: currentturfId!)
                      // _buildStatCard(
                      //   title: "Current Month Revenue",
                      //   value:
                      //       "₹${controller.currentMonthRevenue.value.toStringAsFixed(2)}",
                      // ),
                      // _buildStatCard(
                      //   title: "Past Month Revenue",
                      //   value:
                      //       "₹${controller.pastMonthRevenue.value.toStringAsFixed(2)}",
                      // ),
                      // _buildStatCard(
                      //   title: "Current Month Customers",
                      //   value: controller.currentMonthCustomerCount.value
                      //       .toString(),
                      // ),
                      // _buildStatCard(
                      //   title: "Past Month Customers",
                      //   value: controller.pastMonthCustomerCount.toString(),
                      // ),
                      // _buildStatCard(
                      //   title: "Revenue Change:",
                      //   value:
                      //       " ${controller.revenueChangePercentage.value.toStringAsFixed(2)}%",
                      // ),
                      // _buildStatCard(
                      //   title: " Customer Change:",
                      //   value:
                      //       " ${controller.customerChangePercentage.value.toStringAsFixed(2)}%",
                      // ),
                      // const Divider(height: 32),
                      // Text(
                      //   "📈 Prediction for ${controller.predictedValue['month']}",
                      //   style: const TextStyle(
                      //     fontSize: 18,
                      //     fontWeight: FontWeight.bold,
                      //   ),
                      // ),
                      // _buildStatCard(
                      //   title: "Predicted Revenue",
                      //   value: "₹${controller.predictedValue['revenue']}",
                      // ),
                      // _buildStatCard(
                      //   title: "Predicted Customers",
                      //   value: controller.predictedValue.value['customer_count']
                      //       .toString(),
                      // ),
                    ],
                  ),
                ),
              );
      }),
    );
  }

  Widget _buildStatCard({required String title, required String value}) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      child: ListTile(
        title: Text(title),
        trailing: Text(
          value,
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
