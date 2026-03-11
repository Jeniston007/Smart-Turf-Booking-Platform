import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/owner/tournament/tournamnet_handler.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:turf/screens/tournament_for_user/components_for_tour/tour_card.dart';

class OwnerEventList extends StatelessWidget {
  final String turfId;
  final OwnerEventFilterHandlerController controller;

  OwnerEventList({super.key, required this.turfId})
      : controller = Get.put(OwnerEventFilterHandlerController(turfId: turfId));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButton(
          color: Colors.white,
        ),
        title: Text(
          "Tournament",
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          Obx(() => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(width: 8),
                      ...["All", "Ongoing", "Ended"].map((filter) => Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4.0),
                            child: GestureDetector(
                              onTap: () => controller.applyFilter(filter),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: controller.selectedFilter.value ==
                                          filter
                                      ? Theme.of(context).colorScheme.primary
                                      : ThemeHandler.aprimaryColorWithAlpha(
                                          context),
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                child: Text(
                                  filter.toUpperCase(),
                                  style: CustomTextStyle.labelMedium(context)
                                      .copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1,
                                    color: controller.selectedFilter.value ==
                                            filter
                                        ? Colors.white
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                  ),
                                ),
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 16),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: LoadingProgressIndicator());
              }
              if (controller.filteredTournaments.isEmpty) {
                return Center(
                  child: Text(
                    "No tournaments found.",
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () => controller.fetchTournaments(),
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: controller.filteredTournaments.length,
                  itemBuilder: (context, index) {
                    final tournament = controller.filteredTournaments[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: TournamentCard(tournament: tournament),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
