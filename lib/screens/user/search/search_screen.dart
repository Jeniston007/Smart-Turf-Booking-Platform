import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/tournament_for_user/components_for_tour/tour_card.dart';
import 'package:turf/screens/user/search/search_controller.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/distance_filter_widgets.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:get/get.dart';
import 'package:turf/screens/user/home_u/user_home_screens.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:google_fonts/google_fonts.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen(
      {super.key, this.borderRadius = 30, this.isBackButton = false});

  final double borderRadius;
  final bool isBackButton;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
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
                    fontFamily: GoogleFonts.poppins().fontFamily,
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontFamily: GoogleFonts.poppins().fontFamily,
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: Text(
                'Retry Connection',
                style: TextStyle(
                    fontFamily: GoogleFonts.poppins().fontFamily), // Poppins
              ),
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
    final AppSearchController controller = Get.put(AppSearchController());
    controller.onReady();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              Row(
                spacing: 8,
                children: [
                  if (widget.isBackButton)
                    BackButtonWidget(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: TextFormField(
                        controller: controller.searchController,
                        autofocus: true,
                        style: CustomTextStyle.labelSmall(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                        onChanged: (value) {
                          controller.onSearchQueryChanged(value);
                        },
                        decoration: InputDecoration(
                          prefixIcon: Icon(
                            FluentIcons.search_24_filled,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 20,
                          ),
                          hintStyle:
                              CustomTextStyle.labelSmall(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          filled: true,
                          fillColor:
                              Theme.of(context).colorScheme.surfaceContainer,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHigh,
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 8,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(
                  2,
                  (index) {
                    return GestureDetector(
                      onTap: () => controller.changeTab(index),
                      child: Obx(
                        () => AnimatedContainer(
                          height: 33,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeIn,
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(widget.borderRadius),
                            color: controller.currentIndex.value == index
                                ? const Color.fromARGB(255, 100, 29, 175)
                                : null,
                          ),
                          child: Text(
                            ['Turfs', 'Tournaments'][index],
                            style: GoogleFonts.poppins(
                              // Poppins
                              fontSize: 14,
                              fontWeight: FontWeight.w600, // Medium-Bold
                              color: controller.currentIndex.value == index
                                  ? Theme.of(context)
                                      .colorScheme
                                      .onPrimary // Text color on primary
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant, // Muted color for inactive
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Proximity Search Button
              Obx(() {
                if (controller.currentIndex.value != 0) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ProximitySearchButton(
                        isActive: controller.useProximitySearch.value,
                        isLoading: controller.isLoadingLocation.value,
                        onPressed: () => controller.toggleProximitySearch(),
                      ),
                      if (controller.useProximitySearch.value)
                        Text(
                          '${controller.turfsWithDistance.length} nearby',
                          style: GoogleFonts.poppins(
                            // Poppins
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant, // Muted color
                          ),
                        ),
                    ],
                  ),
                );
              }),
              // Distance Filter Chips
              Obx(() {
                if (controller.currentIndex.value != 0 ||
                    !controller.useProximitySearch.value) {
                  return const SizedBox.shrink();
                }
                return DistanceFilterChips(
                  selectedFilter: controller.selectedDistanceFilter.value,
                  onFilterChanged: (filter) =>
                      controller.changeDistanceFilter(filter),
                  isLoading: controller.isLoading.value,
                );
              }),
              // Stats Display
              Obx(() {
                if (controller.currentIndex.value != 0 ||
                    !controller.useProximitySearch.value ||
                    controller.turfsWithDistance.isEmpty) {
                  return const SizedBox.shrink();
                }
                return TurfDistanceStats(
                  stats: controller.turfDistributionStats,
                );
              }),
              Expanded(
                child: Obx(() {
                  bool isSearchOption = controller.currentIndex.value == 0;

                  if (!isSearchOption) {
                    return SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Center(
                            child: Lottie.asset(
                              'assets/coming_soon.json',
                              width: MediaQuery.of(context).size.width * 0.6,
                              height: MediaQuery.of(context).size.height * 0.3,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Tournament Coming Soon',
                            style: GoogleFonts.poppins(
                              // Poppins
                              fontSize: 18, // Adjusted size
                              fontWeight: FontWeight.w600, // Medium-bold
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'The Tournament feature is currently in development and will be available in the next update.',
                            style: GoogleFonts.poppins(
                              // Poppins
                              fontSize: 14, // Adjusted size
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              height: 1.4, // Line spacing
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }
                  if (controller.isLoading.value) {
                    return const Center(child: LoadingProgressIndicator());
                  } else if (controller.popularTurf.isEmpty) {
                    return Center(
                      child: Text(
                        isSearchOption
                            ? "No turfs found in your city"
                            : "No tournaments found in your city",
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    );
                  } else {
                    final filteredTurfs = isSearchOption
                        ? (controller.useProximitySearch.value
                            ? controller.turfsWithDistance
                                .where((turfWithDistance) {
                                  final query = controller.searchQuery.value
                                      .toLowerCase();
                                  return query.isEmpty ||
                                      turfWithDistance.turf.name
                                          .toLowerCase()
                                          .contains(query);
                                })
                                .map((t) => t.turf)
                                .toList()
                            : controller.popularTurf.where((turf) {
                                final query =
                                    controller.searchQuery.value.toLowerCase();
                                return query.isEmpty ||
                                    turf.name.toLowerCase().contains(query);
                              }).toList())
                        : controller.tournaments.where((tournament) {
                            final query =
                                controller.searchQuery.value.toLowerCase();
                            return query.isEmpty ||
                                tournament.tourName
                                    .toLowerCase()
                                    .contains(query);
                          }).toList();

                    if (filteredTurfs.isEmpty) {
                      return Center(
                        child: Text(
                          isSearchOption
                              ? "No turfs match your search."
                              : "No tournaments match your search.",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      key: ValueKey(filteredTurfs.length.toString() +
                          controller.searchQuery.value),
                      shrinkWrap: true,
                      scrollDirection: Axis.vertical,
                      itemCount: filteredTurfs.length,
                      itemBuilder: (context, index) {
                        var turf = filteredTurfs[index];

                        // Find distance information if using proximity search
                        String? distance;
                        String? distanceCategory;
                        if (controller.useProximitySearch.value &&
                            isSearchOption) {
                          final turfWithDistance = controller.turfsWithDistance
                              .firstWhereOrNull((t) =>
                                  t.turf.docId.id ==
                                  (turf as TurfTemplate).docId.id);
                          if (turfWithDistance != null) {
                            distance = turfWithDistance.formattedDistance;
                            distanceCategory =
                                turfWithDistance.distanceCategory;
                          }
                        }

                        return SizedBox(
                          width: MediaQuery.sizeOf(context).width * 0.99,
                          child: controller.currentIndex.value == 0
                              ? Column(
                                  children: [
                                    AvailableTurfCard(
                                      context: context,
                                      currentTurf: turf as TurfTemplate,
                                      email: controller.currentMe.value!.email,
                                    ),
                                    if (distance != null)
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                              right: 16, bottom: 8),
                                          child: DistanceBadge(
                                            distance: distance,
                                            category: distanceCategory,
                                          ),
                                        ),
                                      ),
                                  ],
                                )
                              : TournamentCard(
                                  tournament: controller.tournaments[index]),
                        );
                      },
                    );
                  }
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
