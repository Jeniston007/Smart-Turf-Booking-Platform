import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:flutter/material.dart';

class UserFavouriteVenueScreen extends StatefulWidget {
  const UserFavouriteVenueScreen({super.key});

  @override
  State<UserFavouriteVenueScreen> createState() =>
      _UserFavouriteVenueScreenState();
}

class _UserFavouriteVenueScreenState extends State<UserFavouriteVenueScreen> {
  bool isLiked = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Container(
        decoration: BoxDecoration(gradient: scaffoldGradient(context)),
        child: Column(
          children: [
            const SizedBox(height: 50),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                spacing: 10,
                children: [
                  BackButtonWidget(
                      color: Theme.of(context).colorScheme.onSurface),
                  Text(
                    'Favourite Venues',
                    overflow: TextOverflow.ellipsis,
                    style: CustomTextStyle.bodyLarge(context).copyWith(
                        color: Theme.of(context).colorScheme.surface,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Container(
                            width: MediaQuery.of(context).size.width * 0.2,
                            height: MediaQuery.of(context).size.height * 0.1,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: Theme.of(context).colorScheme.surfaceDim,
                            ),
                            child: Icon(
                              Icons.sports_soccer,
                              size: 40,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(
                                height: 10,
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Turf Name',
                                      style: CustomTextStyle.titleLarge(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text('Turf Name',
                                      style: CustomTextStyle.titleSmall(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surfaceDim,
                                      )),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Sports Name',
                                style:
                                    CustomTextStyle.bodySmall(context).copyWith(
                                  color:
                                      Theme.of(context).colorScheme.surfaceDim,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Turf Address',
                                style:
                                    CustomTextStyle.bodyLarge(context).copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Price - ₹149',
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Card(
                          color: AppColors
                              .primary, // Set the background color to red
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              'Turfs',
                              style:
                                  CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  isLiked = !isLiked;
                                });
                              },
                              icon: Icon(
                                isLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border, // Like icon
                                color: isLiked
                                    ? Colors.red
                                    : Colors
                                        .white, // Change color based on state
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                // Placeholder for share action
                              },
                              icon: Icon(
                                Icons.share,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        )
                      ],
                    )
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Container(
                            width: MediaQuery.of(context).size.width * 0.2,
                            height: MediaQuery.of(context).size.height * 0.1,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: Colors.grey[500],
                            ),
                            child: Icon(
                              Icons.sports_soccer,
                              size: 40,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(
                                height: 10,
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Turf Name',
                                      style: CustomTextStyle.titleLarge(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    'Turf Name',
                                    style: CustomTextStyle.titleSmall(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceDim,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Sports Name',
                                style:
                                    CustomTextStyle.bodySmall(context).copyWith(
                                  color:
                                      Theme.of(context).colorScheme.surfaceDim,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Turf Address',
                                style:
                                    CustomTextStyle.bodyLarge(context).copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Price - ₹149',
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Card(
                          color: AppColors
                              .tertiary, // Set the background color to red
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              'Torunaments',
                              style:
                                  CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  isLiked = !isLiked;
                                });
                              },
                              icon: Icon(
                                isLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border, // Like icon
                                color: isLiked
                                    ? Colors.red
                                    : Colors
                                        .white, // Change color based on state
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                // Placeholder for share action
                              },
                              icon: Icon(
                                Icons.share,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        )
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
