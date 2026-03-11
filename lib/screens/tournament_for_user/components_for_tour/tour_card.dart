import 'dart:async';

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:turf/screens/tournament_for_user/matches/matches_listing_screen.dart';
import 'package:turf/screens/tournament_for_user/registeration/teams/tournament_details_card.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class TournamentCard extends StatefulWidget {
  final Tournament tournament;

  const TournamentCard({
    super.key,
    required this.tournament,
  });

  @override
  State<TournamentCard> createState() => _TournamentCardState();
}

class _TournamentCardState extends State<TournamentCard> {
  bool _visible = true;
  Timer? _timer;
  bool isFavorite = false;
  int currentImage = 0;

  final List<String> imageUrl = [
    'https://i.pinimg.com/originals/f0/68/17/f06817a3672704b4e429821ea0b0e929.jpg',
    'https://5.imimg.com/data5/LC/IL/MY-14051731/football-turf-1000x1000.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _startBlinking();
  }

  void _startBlinking() {
    _timer = Timer.periodic(const Duration(milliseconds: 700), (timer) {
      setState(() {
        _visible = !_visible;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String formatDate(Timestamp timestamp) {
    final DateTime dateTime = timestamp.toDate().toLocal();
    return DateFormat('E, MMM d').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    final inputTextStyle = CustomTextStyle.bodyMedium(context).copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    );

    String status = widget.tournament.isended
        ? 'Ended'
        : widget.tournament.isstarted
            ? 'Ongoing'
            : 'Upcoming';

    return GestureDetector(
      onTap: () {
        if (status == "Upcoming") {
          Get.to(
              () => TournamentDetailsCard(tournamentid: widget.tournament.id));
        } else {
          Get.to(
              () => MatchesListingScreen(tournamentId: widget.tournament.id));
        }
      },
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.all(15),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Column(
              children: [
                SizedBox(
                  height: 180,
                  child: CarouselSlider(
                    items: imageUrl.map((url) {
                      return Image.network(
                        url,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;

                          return const LoadingProgressIndicator();
                        },
                        errorBuilder: (context, error, stackTrace) => Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                          ),
                          child: Center(
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              size: 32,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                    options: CarouselOptions(
                      height: MediaQuery.sizeOf(context).height * 0.30,
                      enlargeCenterPage: false,
                      autoPlay: true,
                      aspectRatio: 16 / 9,
                      autoPlayCurve: Curves.fastOutSlowIn,
                      autoPlayAnimationDuration:
                          const Duration(milliseconds: 300),
                      viewportFraction: 1.0,
                      onPageChanged: (index, reason) {
                        setState(() {
                          currentImage = index;
                        });
                      },
                      pauseAutoPlayOnTouch: true,
                    ),
                  ),
                ),
                SizedBox(
                  height: 20,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (i) {
                          int displayIndex;
                          if (imageUrl.length <= 3) {
                            displayIndex = i;
                          } else if (currentImage == 0) {
                            displayIndex = i;
                          } else if (currentImage == imageUrl.length - 1) {
                            displayIndex = imageUrl.length - 3 + i;
                          } else {
                            displayIndex = currentImage - 1 + i;
                          }

                          bool isActive = displayIndex == currentImage;

                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: isActive ? 10 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: isActive ? Colors.white : Colors.green,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          );
                        }),
                      ),
                      Positioned(
                        left: 16,
                        child: Icon(
                          Icons.sports_soccer,
                          size: 18,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              top: 15,
              left: 15,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  "Bookable",
                  style: CustomTextStyle.labelMedium(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 15,
              right: 15,
              child: CircleAvatar(
                radius: 15,
                backgroundColor: Colors.grey.withOpacity(0.5),
                child: GestureDetector(
                  onTap: () async {
                    setState(() {
                      isFavorite = !isFavorite;
                    });
                  },
                  child: isFavorite
                      ? const Icon(
                          FluentIcons.heart_20_filled,
                          color: Colors.red,
                          size: 18,
                        )
                      : const Icon(
                          FluentIcons.heart_20_filled,
                          color: Colors.white,
                          size: 18,
                        ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.elliptical(
                        MediaQuery.of(context).size.width, 45.0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 15),
                    Text(
                      " ${formatDate(widget.tournament.tourStartDate)} ${widget.tournament.tourStartTime} ",
                      style: CustomTextStyle.labelLarge(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        IconText(
                          icon: Icons.location_on,
                          text: 'Erode',
                          iconTextStyle: inputTextStyle,
                        ),
                        const Spacer(),
                        Wrap(
                          children: [
                            Text(
                              '₹${widget.tournament.tourEntryFeePerTeam}/',
                              style:
                                  CustomTextStyle.labelMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Icon(
                              Icons.person,
                              size: 15,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class IconText extends StatelessWidget {
  final IconData icon;
  final String text;
  final TextStyle iconTextStyle;
  final bool isTitle;
  final String? title;

  const IconText({
    super.key,
    required this.icon,
    required this.text,
    required this.iconTextStyle,
    this.isTitle = false,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 4),
        if (isTitle && title != null)
          Text(
            title!,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        const SizedBox(width: 4),
        Text(text, style: iconTextStyle),
      ],
    );
  }
}
