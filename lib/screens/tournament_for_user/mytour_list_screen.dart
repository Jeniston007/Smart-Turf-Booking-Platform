import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:turf/screens/tournament_for_user/components_for_tour/mytour_card.dart';
import 'package:turf/screens/tournament_for_user/controller_for_listing/my_event_handler.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MyEventsScreen extends StatelessWidget {
  final String userId;
  final String userEmail;

  const MyEventsScreen(
      {super.key, required this.userId, required this.userEmail});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MyEventListingController>(
      init: MyEventListingController(userId: userId, userEmail: userEmail),
      dispose: (_) =>
          Get.delete<MyEventListingController>(), // ✅ Proper disposal
      builder: (controller) {
        return Column(
          children: [
            const SizedBox(height: 10),

            // 🔹 Filter Buttons
            Obx(
              () => Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: ["My Teams", "Me as Player"].map((filter) {
                  return GestureDetector(
                    onTap: () {
                      controller.applyFilter(filter);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: controller.selectedFilter.value == filter
                            ? Theme.of(context).colorScheme.primary
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(filter,
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: controller.selectedFilter.value == filter
                                ? Colors.white
                                : Colors.black,
                            fontWeight: FontWeight.bold,
                          )),
                    ),
                  );
                }).toList(),
              ),
            ),

            // 🔹 Event List
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: LoadingProgressIndicator());
                }
                if (controller.userTournaments.isEmpty) {
                  return Center(
                      child: Text(
                    "No events found",
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ));
                }
                return ListView.builder(
                  itemCount: controller.userTournaments.length,
                  itemBuilder: (context, index) {
                    Tournament tournament = controller.userTournaments[index];
                    return MyTournamentCard(
                      tournament: tournament,
                      usersemail: userEmail,
                      isplayer:
                          controller.selectedFilter.value == "Me as Player",
                    );
                  },
                );
              }),
            ),
          ],
        );
      },
    );
  }
}
