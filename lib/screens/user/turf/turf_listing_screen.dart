import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:turf/screens/user/fav/favourite_service.dart';
import 'package:turf/screens/user/search/search_screen.dart';
import 'package:turf/screens/user/turf/controller/turf_listing_controller.dart';
import 'package:turf/screens/user/turf/user_turf_detail_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TurfListingScreen extends StatefulWidget {
  const TurfListingScreen({super.key});

  @override
  State<TurfListingScreen> createState() => _TurfListingScreenState();
}

class _TurfListingScreenState extends State<TurfListingScreen> {
  final currentUser = FirebaseAuth.instance.currentUser!;

  UUser? currentMe;
  Future<void> _fetchUser() async {
    final userRef = await FirebaseFirestore.instance
        .collection('Users')
        .where('email', isEqualTo: currentUser.email)
        .limit(1)
        .get();
    if (userRef.docs.isNotEmpty) {
      setState(() {
        currentMe =
            userRef.docs.map((value) => UUser.fromFirestore(value)).toList()[0];
      });
    }
  }

  @override
  void initState() {
    _fetchUser();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final TurfListingController controller = Get.put(TurfListingController());
    final List<Widget> dropDown = [
      DropdownButtonExample(
        hintText: 'Sports',
        dropdownOptions: controller.turfSports,
        controllerTag: 'sports',
      ),
      const DropdownButtonExample(
        hintText: 'Price',
        dropdownOptions: ['Low to High', 'High to Low', 'none'],
        controllerTag: 'price',
      ),
      DropdownButtonExample(
        hintText: 'Place',
        dropdownOptions: controller.turfplaces,
        controllerTag: 'place',
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        leading: BackButtonWidget(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        title: Text(
          'Turfs',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              FluentIcons.search_24_filled,
              color: Theme.of(context).colorScheme.onSurface,
              size: 20,
            ),
            onPressed: () {
              Get.to(() => const SearchScreen(
                    isBackButton: true,
                  ));
            },
          )
        ],
      ),
      body: Column(
        children: [
          const SizedBox(
            height: 8,
          ),
          SizedBox(
            height: 30,
            child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: dropDown.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: dropDown[index],
                  );
                }),
          ),
          Obx(() {
            final List turfs = controller.popularTurf;
            return Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                scrollDirection: Axis.vertical,
                itemCount: turfs.length,
                itemBuilder: (context, index) {
                  var turf = turfs[index];
                  return SizedBox(
                    width: MediaQuery.sizeOf(context).width * 0.99,
                    child: popularTurfCard(
                        turf, currentMe!.email, controller.imageUrl),
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget popularTurfCard(
    TurfTemplate currentTurf,
    String email,
    List<String> imageUrl,
  ) {
    bool isliked = currentTurf.favTurfList.contains(email);
    FavouriteService favouriteService = FavouriteService();
    // int currentImage = 0;
    // if (currentTurf.selectedImages.isNotEmpty) {
    //   currentImage = imageUrl.indexOf(currentTurf.selectedImages[0]);
    // }
    return GestureDetector(
        onTap: () {
          Get.to(() => UserTurfDetailScreen(
                turf: currentTurf,
                favourite: isliked,
                // currentUserName: currentUserName,
              ));
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12.0),
          child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              margin: const EdgeInsets.all(15),
              clipBehavior: Clip.antiAlias,
              child: Stack(children: [
                Column(
                  children: [
                    Stack(
                      children: [
                        SizedBox(
                          height: 180,
                          child: currentTurf.selectedImages.isNotEmpty
                              ? CarouselSlider(
                                  items: currentTurf.selectedImages.map((url) {
                                    return ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        url,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                                    );
                                  }).toList(),
                                  options: CarouselOptions(
                                    height: MediaQuery.sizeOf(context).height *
                                        0.30,
                                    enlargeCenterPage: false,
                                    autoPlay: true,
                                    aspectRatio: 16 / 9,
                                    autoPlayCurve: Curves.fastOutSlowIn,
                                    autoPlayAnimationDuration:
                                        const Duration(milliseconds: 300),
                                    viewportFraction: 1.0,
                                    onPageChanged: (index, reason) {
                                      // setState(() {
                                      //   currentImage = index;
                                      // });
                                    },
                                    pauseAutoPlayOnTouch: true,
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    "No image right now",
                                    style:
                                        CustomTextStyle.headlineSmall(context)
                                            .copyWith(
                                                color: Theme.of(context)
                                                    .secondaryHeaderColor),
                                  ),
                                ),
                        ),
                        const Positioned(
                          top: 125,
                          left: 0,
                          right: 300,
                          child: Icon(Icons.sports_soccer,
                              size: 18, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 45),
                  ],
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  top: 10,
                  right: 10,
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: Colors.grey.withOpacity(0.5),
                    child: GestureDetector(
                        onTap: () {
                          isliked
                              ? {
                                  favouriteService.updateDisFavTurf(
                                      currentMe!.email, currentTurf.docId.id)
                                }
                              : {
                                  favouriteService.updateFavTurf(
                                      currentMe!.email, currentTurf.docId.id)
                                };
                        },
                        child: isliked
                            ? const Icon(
                                FluentIcons.heart_20_filled,
                                color: Colors.red,
                                size: 18,
                              )
                            : const Icon(
                                FluentIcons.heart_20_filled,
                                color: Colors.white,
                                size: 18,
                              )),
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
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              currentTurf.name,
                              style:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '₹${currentTurf.pricePerHour}',
                              style:
                                  CustomTextStyle.labelMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Mission Road ( ~1.1 Kms)",
                          style: CustomTextStyle.labelMedium(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ])),
        ));
  }
}

class DropdownButtonExample extends StatelessWidget {
  const DropdownButtonExample(
      {super.key,
      required this.dropdownOptions,
      required this.hintText,
      required this.controllerTag});

  final List<String> dropdownOptions;
  final String hintText;
  final String controllerTag;

  String getDropdownValue(String tag) {
    try {
      return Get.find<DropDownController>(tag: tag).dropdownValue.value;
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final DropDownController controller =
        Get.put(DropDownController(), tag: controllerTag);
    if (controller.dropDownOption.isEmpty) {
      controller.setOptions(dropdownOptions);
    }
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: ThemeHandler.aprimaryColorWithAlpha(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade700),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Obx(
        () {
          return DropdownButton<String>(
            value: controller.dropdownValue.value.isNotEmpty
                ? controller.dropdownValue.value
                : null,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
            hint: Text(
              hintText,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            iconDisabledColor: Theme.of(context).colorScheme.onSurface,
            iconEnabledColor: Theme.of(context).colorScheme.onSurface,
            onChanged: (String? value) {
              if (value != null) {
                if (value == 'none') {
                  controller.setValue('');
                  Get.find<TurfListingController>().filterTurfs();
                } else {
                  controller.setValue(value);
                  Get.find<TurfListingController>().filterTurfs();
                }
              }
            },
            underline: const SizedBox(),
            isExpanded: false,
            borderRadius: BorderRadius.circular(8),
            focusColor: Colors.grey,
            dropdownColor: ThemeHandler.aprimaryColorWithAlpha(context),
            icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black),
            selectedItemBuilder: (BuildContext context) {
              return controller.dropDownOption.map((String value) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    controller.dropdownValue.value,
                  ),
                );
              }).toList();
            },
            items: controller.dropDownOption
                .map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(
                  value,
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
