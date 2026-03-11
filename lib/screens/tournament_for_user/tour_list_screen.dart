import 'package:turf/screens/tournament_for_user/controller_for_listing/all_event_handler.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
// <-- Add this import
import 'package:lottie/lottie.dart';

class EventList extends StatelessWidget {
  final EventFilterHandlerController controller =
      Get.put(EventFilterHandlerController());

  EventList({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text("Tournament"),
          // actions: [
          //   IconButton(
          //     icon: const Icon(FluentIcons.search_24_regular),
          //     onPressed: () {
          //       Get.to(() => const SearchScreen(
          //             isBackButton: true,
          //           ));
          //     },
          //   ),
          // ],
        ),
        body: Column(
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
              style: CustomTextStyle.titleLarge(context).copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'The Tournament feature is currently in development and will be available in the next update.',
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        )
        // Column(
        //   children: [
        //     const SizedBox(height: 20),
        //     GestureDetector(
        //       onTap: () {},
        //       child: Container(
        //         height: 42,
        //         width: 250,
        //         alignment: Alignment.center,
        //         decoration: BoxDecoration(
        //           color: Theme.of(context).colorScheme.surfaceContainer,
        //           borderRadius: BorderRadius.circular(8),
        //           border: Border.all(
        //             color: Theme.of(context).colorScheme.surfaceContainerHighest,
        //           ),
        //         ),
        //         child: Text(
        //           "Upcoming Tournaments",
        //           style: CustomTextStyle.labelLarge(context).copyWith(
        //             color: Theme.of(context).colorScheme.onSurface,
        //             fontWeight: FontWeight.bold,
        //           ),
        //         ),
        //       ),
        //     ),

        //     const SizedBox(height: 20),

        //     /// Carousel Slider below the badge
        //     CarouselSlider(
        //       options: CarouselOptions(
        //         height: 160.0,
        //         autoPlay: true,
        //         enlargeCenterPage: true,
        //         viewportFraction: 0.85,
        //         aspectRatio: 16 / 9,
        //         autoPlayInterval: const Duration(seconds: 3),
        //       ),
        //       items: [
        //         'https://cdn.tournamentsites.com/uploads/sites/134/2023/09/Spring-Turf-Battle-1-1024x746.png',
        //         'https://tse4.mm.bing.net/th/id/OIP._NYOj9Gzm2JLGX4jWmx_MAHaE7?rs=1&pid=ImgDetMain',
        //         'https://i.pinimg.com/originals/f0/68/17/f06817a3672704b4e429821ea0b0e929.jpg',
        //       ].map((imageUrl) {
        //         return Builder(
        //           builder: (BuildContext context) {
        //             return ClipRRect(
        //               borderRadius: BorderRadius.circular(10),
        //               child: Image.network(
        //                 imageUrl,
        //                 fit: BoxFit.cover,
        //                 width: double.infinity,
        //                 loadingBuilder: (context, child, loadingProgress) {
        //                   if (loadingProgress == null) return child;

        //                   return const LoadingProgressIndicator();
        //                 },
        //                 errorBuilder: (context, error, stackTrace) => Container(
        //                   decoration: BoxDecoration(
        //                     borderRadius: BorderRadius.circular(6),
        //                     color: Theme.of(context)
        //                         .colorScheme
        //                         .surfaceContainerHighest,
        //                   ),
        //                   child: Center(
        //                     child: Icon(
        //                       Icons.image_not_supported_outlined,
        //                       size: 32,
        //                       color:
        //                           Theme.of(context).colorScheme.onSurfaceVariant,
        //                     ),
        //                   ),
        //                 ),
        //               ),
        //             );
        //           },
        //         );
        //       }).toList(),
        //     ),

        //     const SizedBox(height: 20),

        //     const Divider(
        //       color: Colors.grey,
        //       thickness: 1,
        //     ),
        //     const SizedBox(height: 10),

        //     /// Filter Buttons
        //     Obx(() => Padding(
        //           padding: const EdgeInsets.symmetric(horizontal: 10.0),
        //           child: Row(
        //             mainAxisAlignment: MainAxisAlignment.start,
        //             children: [
        //               "All",
        //               "Ongoing",
        //               "Ended",
        //             ]
        //                 .map((filter) => GestureDetector(
        //                       onTap: () => controller.applyFilter(filter),
        //                       child: Container(
        //                         margin: const EdgeInsets.only(right: 8),
        //                         padding: const EdgeInsets.symmetric(
        //                             horizontal: 8, vertical: 5),
        //                         decoration: BoxDecoration(
        //                           color: controller.selectedFilter.value == filter
        //                               ? ThemeHandler.aprimaryColorWithAlpha(
        //                                   context)
        //                               : Colors.transparent,
        //                           borderRadius: BorderRadius.circular(25),
        //                           border: Border.all(
        //                             color:
        //                                 controller.selectedFilter.value == filter
        //                                     ? Colors.grey.shade700
        //                                     : Colors.transparent,
        //                           ),
        //                         ),
        //                         child: Text(
        //                           filter.toUpperCase(),
        //                           style: CustomTextStyle.labelMedium(context)
        //                               .copyWith(
        //                             fontWeight: FontWeight.w700,
        //                             letterSpacing: 1.5,
        //                             color:
        //                                 Theme.of(context).colorScheme.onSurface,
        //                           ),
        //                         ),
        //                       ),
        //                     ))
        //                 .toList(),
        //           ),
        //         )),

        //     const SizedBox(height: 10),

        //     /// Tournament List
        //     Expanded(
        //       child: Obx(() {
        //         if (controller.isLoading.value) {
        //           return const Center(child: LoadingProgressIndicator());
        //         }
        //         if (controller.filteredTournaments.isEmpty) {
        //           return Center(
        //             child: Text(
        //               "No tournaments found.",
        //               style: CustomTextStyle.bodyMedium(context).copyWith(
        //                 color: Theme.of(context).colorScheme.onSurface,
        //                 fontWeight: FontWeight.bold,
        //               ),
        //             ),
        //           );
        //         }

        //         return ListView.builder(
        //           itemCount: controller.filteredTournaments.length,
        //           itemBuilder: (context, index) {
        //             Tournament tournament = controller.filteredTournaments[index];
        //             return TournamentCard(tournament: tournament);
        //           },
        //         );
        //       }),
        //     ),
        //   ],
        // ),
        );
  }
}
