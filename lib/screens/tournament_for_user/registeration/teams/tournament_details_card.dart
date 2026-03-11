import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/tournament_for_user/registeration/teams/prizes_details_screen.dart';
import 'package:turf/screens/tournament_for_user/registeration/teams/teams_listing_screen.dart';
import 'package:turf/screens/tournament_for_user/registeration/teams/tour_description_screen.dart';
import 'package:turf/screens/tournament_for_user/registeration/teams/tournament_rules_regulations_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:get/get.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:intl/intl.dart';

class TournamentDetailsCard extends StatelessWidget {
  final String tournamentid;

  // optional fallback images if the tour has no banners
  static const List<String> _fallbackImages = [
    'https://i.pinimg.com/originals/f0/68/17/f06817a3672704b4e429821ea0b0e929.jpg',
    'https://5.imimg.com/data5/LC/IL/MY-14051731/football-turf-1000x1000.jpg',
  ];

  const TournamentDetailsCard({super.key, required this.tournamentid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButtonWidget(),
        title: Text(
          'Tournament Detail',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('Tournaments')
            .doc(tournamentid)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: LoadingProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Text(
                'Tournament not found',
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }

          final tournament = Tournament.fromMap(
            snapshot.data!.data() as Map<String, dynamic>,
            snapshot.data!.id,
          );

          return Scaffold(
            bottomNavigationBar: _buildBottomBar(context, tournament),
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  spacing: 15,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Banner gallery
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: _buildImageGallery(
                        context,
                        tournament.tourBanners,
                      ),
                    ),
                    // Name
                    Text(
                      tournament.tourName,
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    // Details
                    _buildDetailSection(
                      FluentIcons.clock_24_regular,
                      'Start Time',
                      '${_formatDate(tournament.tourStartDate)} '
                          '${tournament.tourStartTime} Onwards',
                      context,
                    ),
                    _buildDetailSection(
                      FluentIcons.location_24_regular,
                      'Location Type',
                      tournament.tourPlaceType,
                      context,
                    ),
                    const Divider(),

                    /// “Short cards” that can expand to another page
                    tourDetailsMethod(
                      context,
                      tournament.organizedBy,
                      'Organized By',
                      () {},
                    ),
                    tourDetailsMethod(
                      context,
                      tournament.tourSport,
                      'Sport Type',
                      () {},
                    ),
                    tourDetailsMethod(
                      context,
                      tournament.tourPlaceType,
                      'Location Type',
                      () {},
                    ),
                    tourDetailsMethod(
                      context,
                      tournament.tourDescription,
                      'Description',
                      () {
                        Get.to(() => TourMoreViewScreen(
                              tourDescription: tournament.tourDescription,
                            ));
                      },
                    ),
                    tourDetailsMethod(
                      context,
                      tournament.tourRules,
                      'Rules & Regulations',
                      () {
                        Get.to(
                          () => TournamentRulesScreen(
                              tourRules: tournament.tourRules),
                        );
                      },
                    ),
                    tourDetailsMethod(
                      context,
                      '',
                      'Prize & Trophies',
                      () {
                        Get.to(() => const PrizesDetailsScreen());
                      },
                    ),

                    // Numeric / status facts
                    _buildDetailSection(
                      FluentIcons.people_24_regular,
                      'Player Age Group',
                      tournament.tourPlayerAgeGroup,
                      context,
                    ),
                    _buildDetailSection(
                      FluentIcons.people_team_24_regular,
                      'Total Teams',
                      tournament.tourTeamCount.toString(),
                      context,
                    ),
                    _buildDetailSection(
                      FluentIcons.people_add_24_regular,
                      'Team Size',
                      tournament.tourTeamSize.toString(),
                      context,
                    ),
                    _buildDetailSection(
                      FluentIcons.money_24_regular,
                      'Entry Fee per Team',
                      '₹${tournament.tourEntryFeePerTeam}',
                      context,
                    ),
                    _buildDetailSection(
                      FluentIcons.flag_24_regular,
                      'Status',
                      tournament.isstarted
                          ? 'Ongoing'
                          : (tournament.isended ? 'Ended' : 'Upcoming'),
                      context,
                      highlightStatus: true,
                    ),

                    const SizedBox(height: 16),

                    // Show another copy of the gallery at the bottom (optional)
                    if (tournament.tourBanners.isNotEmpty)
                      _buildImageGallery(context, tournament.tourBanners),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Bottom bar with price and “Book now”
  Widget _buildBottomBar(BuildContext context, Tournament tournament) {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Price Starts \nfrom ₹ ${tournament.tourEntryFeePerTeam}',
            style: CustomTextStyle.labelLarge(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          GestureDetector(
            onTap: () {
              Get.to(() => TeamsListingRegistrationScreen(
                    tournamentId: tournamentid,
                  ));
            },
            child: Container(
              height: 30,
              width: 99,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 100, 29, 175),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'Book now',
                style: CustomTextStyle.labelLarge(context).copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ----------------------------------------------------------------------- */
  /* HELPERS – small reusable widgets & funcs                                */
  /* ----------------------------------------------------------------------- */

  /// Tiny card-style row with tap-through
  Column tourDetailsMethod(
    BuildContext context,
    String text,
    String title,
    VoidCallback onTap,
  ) {
    String truncate(String val) {
      final words = val.split(' ');
      return words.length <= 4 ? val : '${words.sublist(0, 4).join(' ')}...';
    }

    return Column(
      spacing: 15,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: CustomTextStyle.labelLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: 43,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              borderRadius: BorderRadius.circular(10),
              color: Theme.of(context).colorScheme.surfaceContainer,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    truncate(text),
                    style: CustomTextStyle.labelMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  FluentIcons.chevron_right_24_filled,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// One-liner info row
  Widget _buildDetailSection(
    IconData icon,
    String title,
    String value,
    BuildContext context, {
    bool highlightStatus = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: highlightStatus
                    ? (value == 'Ongoing'
                        ? Colors.green
                        : value == 'Ended'
                            ? Colors.red
                            : Colors.orange)
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight:
                    highlightStatus ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Pretty date representation
  String _formatDate(Timestamp timestamp) {
    final dateTime = timestamp.toDate().toLocal();
    return DateFormat('E, MMM d').format(dateTime);
  }

  /* ----------------------------------------------------------------------- */
  /* IMAGE GALLERY                                                           */
  /* ----------------------------------------------------------------------- */

  Widget _buildImageGallery(BuildContext context, List<String> banners) {
    final images = banners.isNotEmpty ? banners : _fallbackImages;

    return CarouselSlider(
      options: CarouselOptions(
        height: 160,
        enlargeCenterPage: true,
        autoPlay: true,
        aspectRatio: 16 / 9,
        autoPlayCurve: Curves.fastOutSlowIn,
        enableInfiniteScroll: true,
        autoPlayAnimationDuration: const Duration(milliseconds: 800),
        viewportFraction: 0.8,
      ),
      items: images.map((url) {
        return Builder(
          builder: (BuildContext context) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (context, error, stackTrace) =>
                    const Center(child: Icon(Icons.broken_image)),
              ),
            );
          },
        );
      }).toList(),
    );
  }
}
