import 'dart:async';

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:turf/screens/tournament_for_user/matches/matches_listing_screen.dart';
import 'package:turf/screens/tournament_for_user/registeration/teams/team_details_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MyTournamentCard extends StatefulWidget {
  final Tournament tournament;
  final String usersemail;
  final bool isplayer;
  const MyTournamentCard({
    super.key,
    required this.tournament,
    required this.usersemail,
    required this.isplayer,
  });

  @override
  State<MyTournamentCard> createState() => _MyTournamentCardState();
}

class _MyTournamentCardState extends State<MyTournamentCard> {
  bool _visible = true;
  Timer? _timer;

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

  @override
  Widget build(BuildContext context) {
    String status = widget.tournament.isended
        ? 'Ended'
        : widget.tournament.isstarted
            ? 'Ongoing'
            : 'Upcoming';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.all(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tournament Image
            // ClipRRect(
            //   borderRadius: BorderRadius.circular(10),
            //   child: Image.network(
            //     tournament.tourBanners.isEmpty
            //         ? 'tournament'
            //         : tournament.tourBanners[0],
            //     height: 180,
            //     width: double.infinity,
            //     fit: BoxFit.cover,
            //     errorBuilder: (context, error, stackTrace) =>
            //         const Icon(Icons.image, size: 100, color: Colors.grey),
            //   ),
            // ),
            const SizedBox(height: 10),

            // Tournament Name
            Text(
              widget.tournament.tourName,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),

            // Tournament Details
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const IconText(icon: Icons.location_on, text: 'Erode'),
                IconText(
                    icon: Icons.alarm, text: widget.tournament.tourStartTime),
              ],
            ),
            Row(
              children: [
                IconText(
                    icon: Icons.calendar_today,
                    text:
                        'Starts on:${widget.tournament.tourStartDate.toDate().toString().split(' ')[0]}'),
              ],
            ),

            // Rules & Description (Limited to 3 Lines)
            LimitedText(icon: Icons.rule, text: widget.tournament.tourRules),
            LimitedText(
                icon: Icons.description,
                text: widget.tournament.tourDescription),

            // Status Chip
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (status != 'Ended')
                  Align(
                    child: GestureDetector(
                      onTap: () {
                        if (status == "Upcoming") {
                          Get.to(() => TeamDetailsScreen(
                                userEmail: widget.usersemail,
                                tournamentId: widget.tournament.id,
                                isplayer: widget.isplayer,
                              ));
                        } else if (status == "Ongoing") {
                          Get.to(() => MatchesListingScreen(
                              tournamentId: widget.tournament.id));
                        } else if (status == "Ended") {
                          Get.to(() => MatchesListingScreen(
                              tournamentId: widget.tournament.id));
                        }
                      },
                      child: Chip(
                        padding:
                            const EdgeInsets.only(bottom: 2, right: 5, left: 5),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        // avatar: status != "Upcoming"
                        //     ? const Icon(Icons.visibility, color: Colors.white)
                        //     : null, // Hide icon for "Register"
                        side: status == "Ongoing"
                            ? const BorderSide(color: Colors.red, width: 1.5)
                            : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        label: status == "Ongoing"
                            ? Row(
                                spacing: 4,
                                children: [
                                  Text(
                                    "Live",
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  AnimatedOpacity(
                                    opacity: _visible ? 1.0 : 0.0,
                                    duration: const Duration(milliseconds: 500),
                                    child: Container(
                                      margin: const EdgeInsets.only(top: 2.5),
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                status == "Upcoming"
                                    ? "Update Member"
                                    : "View Score",
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                        backgroundColor: status == "Ongoing"
                            ? Colors.transparent
                            : Theme.of(context).colorScheme.primary,
                        // backgroundColor: status == "Ended"
                        //     ? Colors.red
                        //     : status == "Ongoing"
                        //         ? Colors.blue
                        //         : Colors
                        //             .green, // Green for "Register", Blue for "Live", Red for "Score"
                      ),
                    ),
                  ),
                Align(
                  child: Chip(
                    padding:
                        const EdgeInsets.only(bottom: 2, right: 5, left: 5),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text(
                      status,
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}

class IconText extends StatelessWidget {
  final IconData icon;
  final String text;

  const IconText({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 4),
        Text(text,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            )),
      ],
    );
  }
}

class LimitedText extends StatelessWidget {
  final IconData icon;
  final String text;

  const LimitedText({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
