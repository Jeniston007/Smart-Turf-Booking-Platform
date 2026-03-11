// ignore_for_file: must_be_immutable
import 'package:turf/screens/admin/2turf_management/tabs/booking_tab_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/finance_tab_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/overview_tab_screen.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/user/booking/user_booking_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart' as share_plus;

class TurfViewScreen extends StatefulWidget {
  TurfTemplate turf;
  int initialTabIndex; // Add this parameter

  TurfViewScreen({
    super.key,
    required this.turf,
    this.initialTabIndex = 0,
  });

  @override
  State<TurfViewScreen> createState() => _TurfViewScreenState();
}

class _TurfViewScreenState extends State<TurfViewScreen> {
  late TurfTemplate currentTurf;
  late TabController? _tabController; // Make it nullable

  @override
  void initState() {
    super.initState();
    currentTurf = TurfTemplate.fromFirestore(widget.turf.docId);

    // Initialize tab controller after widgets are built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_tabController != null && widget.initialTabIndex < 4) {
        _tabController!.animateTo(widget.initialTabIndex);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: DefaultTabController(
        length: 4,
        child: Builder(
          builder: (context) {
            // Get the DefaultTabController for this context
            final tabController = DefaultTabController.of(context);
            _tabController = tabController;

            // Programmatically switch to initial tab
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (widget.initialTabIndex < 4 &&
                  tabController.index != widget.initialTabIndex) {
                tabController.animateTo(widget.initialTabIndex);
              }
            });

            return NestedScrollView(
              headerSliverBuilder: (context, value) {
                return [
                  SliverAppBar(
                    actions: [
                      IconButton(
                        onPressed: () async {
                          final String turfName = currentTurf.name;
                          final String turfLocation = currentTurf.location;
                          final String turfId = currentTurf.docId.id;

                          await share_plus.Share.share(
                            'Check out $turfName at $turfLocation on turf!\n\n'
                            'Book your slot now: https://turf.com/turf/$turfId\n\n'
                            '📍 Location: $turfLocation\n'
                            '⚽ Turf: $turfName',
                            subject: 'Book $turfName on turf',
                          );

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Shared successfully!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.share,
                          color: AppColors.white,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    elevation: 40,
                    backgroundColor: AppColors.tertiary,
                    expandedHeight: 180,
                    collapsedHeight: 80,
                    snap: false,
                    pinned: true,
                    floating: false,
                    leading: const BackButtonWidget(color: AppColors.white),
                    flexibleSpace: Container(
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(
                            bottomRight: Radius.circular(16),
                            bottomLeft: Radius.circular(16)),
                        gradient: LinearGradient(
                          colors: [
                            Color.fromARGB(255, 176, 98, 255),
                            Color.fromARGB(255, 140, 40, 239),
                            Color.fromARGB(255, 134, 39, 230),
                            Color.fromARGB(255, 126, 35, 218),
                            Color.fromARGB(255, 105, 27, 182),
                            Color.fromARGB(255, 90, 24, 154),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: FlexibleSpaceBar(
                        titlePadding: const EdgeInsets.only(
                            left: 50, bottom: 50, top: 10),
                        title: Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.start,
                          crossAxisAlignment: WrapCrossAlignment.start,
                          children: [
                            if (totalWidth > 800)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  "https://static.vecteezy.com/system/resources/previews/011/459/144/non_2x/illustration-of-camping-ground-logo-artillustration-of-camping-ground-logo-art-vector.jpg",
                                  height: 70,
                                  width: 70,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(currentTurf.name,
                                    style: CustomTextStyle.labelLarge(context)
                                        .copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface)),
                                Wrap(
                                  spacing: 3,
                                  children: [
                                    const Icon(
                                      FluentIcons.location_24_filled,
                                      size: 15,
                                      color: AppColors.white,
                                    ),
                                    Text(currentTurf.location,
                                        style:
                                            CustomTextStyle.labelLarge(context)
                                                .copyWith(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    bottom: TabBar(
                      controller: tabController, // Connect the controller
                      unselectedLabelStyle:
                          CustomTextStyle.labelLarge(context).copyWith(
                        color: AppColors.lightBlue,
                      ),
                      labelStyle: CustomTextStyle.labelLarge(context).copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.white,
                      ),
                      indicatorColor: AppColors.white,
                      indicatorSize: TabBarIndicatorSize.label,
                      indicatorWeight: 4,
                      isScrollable: true,
                      dividerColor: Colors.transparent,
                      labelPadding: const EdgeInsets.only(right: 20, left: 20),
                      tabs: const [
                        Tab(text: 'Overview'),
                        Tab(text: 'Booking History'),
                        Tab(text: 'Online Booking'),
                        Tab(text: 'Offline Booking'),
                      ],
                    ),
                  ),
                ];
              },
              body: TabBarView(
                controller: tabController, // Connect the controller
                children: [
                  //Overview
                  OverviewScreen(
                    turfData: currentTurf,
                  ),
                  //Finance
                  BookingHistoryScreen(turfId: widget.turf.docId.id),
                  //online Booking
                  TurfBookingPage(
                    turfId: widget.turf.docId.id,
                  ),
                  //offline Booking
                  UserBookingScreen(
                    turfId: widget.turf.docId,
                    turfSize: widget.turf.turfSize,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
