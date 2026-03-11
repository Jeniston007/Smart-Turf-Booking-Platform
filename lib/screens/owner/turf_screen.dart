// ignore_for_file: must_be_immutable

// import 'package:turf/screens/admin/2turf_management/tabs/booking_tab_screen.dart';
// import 'package:turf/screens/admin/2turf_management/tabs/finance_tab_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/booking_tab_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/offline_bookings_tab_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/overview_tab_screen.dart';
// import 'package:turf/screens/admin/2turf_management/tabs/status_tab_screen.dart';
// import 'package:turf/screens/admin/2turf_management/tabs/tornoment/tornoment_listing_screen.dart';
// import 'package:turf/screens/admin/4action/action_screen.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

class TurfDetailScreen extends StatefulWidget {
  DocumentSnapshot? turfDocid;
  TurfDetailScreen({super.key, required this.turfDocid});

  @override
  State<TurfDetailScreen> createState() => _TurfViewScreenState();
}

class _TurfViewScreenState extends State<TurfDetailScreen> {
  late TurfTemplate currentTurf;

  @override
  void initState() {
    super.initState();
    currentTurf = TurfTemplate.fromFirestore(widget.turfDocid!);
  }

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: DefaultTabController(
        length: 3,
        child: NestedScrollView(
          headerSliverBuilder: (context, value) {
            return [
              SliverAppBar(
                actions: const [
                  IconButton(
                    onPressed: null,
                    icon: Icon(
                      FluentIcons.edit_16_filled,
                      color: AppColors.white,
                      size: 15,
                    ),
                  ),
                  SizedBox(width: 10),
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
                    titlePadding:
                        const EdgeInsets.only(left: 50, bottom: 50, top: 10),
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
                                    style: CustomTextStyle.labelLarge(context)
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
                    // Tab(text: 'Tornoments'),
                    // Tab(text: 'Finance'),
                    Tab(text: 'Online Booking'),
                    Tab(text: 'Offline Booking'),
                    // Tab(text: 'Action'),
                    // Tab(text: 'Status'),
                  ],
                ),
              ),
            ];
          },
          body: TabBarView(
            children: [
              //Overview
              OverviewScreen(turfData: currentTurf),
              // tornoments
              // TournamentListScreen(turfId: widget.turfDocid!.id),
              // //Finance
              // const FinanceTabScreen(),
              // //online Booking
              TurfBookingPage(
                turfId: widget.turfDocid!.id,
              ),
              //offline Booking

              OfflineBookingScreen(
                turfId: currentTurf.docId,
                turfSize: currentTurf.turfSize,
              ),
              //Action
              // const ActionScreen(),
              // //Status
              // StatusScreen(),
            ],
          ),
        ),
      ),
    );
  }
}
