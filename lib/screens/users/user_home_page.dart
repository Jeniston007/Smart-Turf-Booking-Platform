import 'package:turf/theme/app_text_theme.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

class UserHomePage extends StatefulWidget {
  const UserHomePage({super.key});

  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _UserHomePageState extends State<UserHomePage> {
  List<bool> favoriteList = [false, false, false, false, false];

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final totalHeight = MediaQuery.of(context).size.height;
    final totalWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            children: [
              CarouselSlider(
                options: CarouselOptions(
                  height: screenHeight * 0.2,
                  autoPlay: true,
                  enlargeCenterPage: true,
                  aspectRatio: 16 / 9,
                  viewportFraction: 10,
                ),
                items: [
                  _buildSliderCard(
                      "https://img.freepik.com/premium-photo/international-sports-day-6-april_10221-19063.jpg"),
                  _buildSliderCard(
                      "https://img.freepik.com/premium-photo/international-sports-day-6-april_10221-19063.jpg"),
                  _buildSliderCard(
                    "https://img.freepik.com/premium-photo/international-sports-day-6-april_10221-19063.jpg",
                  ),
                ],
              ),
              const SizedBox(height: 15),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    InkWell(
                      onTap: () {},
                      child: SizedBox(
                        height: totalHeight * 0.08,
                        width: totalWidth * 0.23,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              FluentIcons.sport_baseball_20_filled,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 25.0,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              "Rubby",
                              style:
                                  CustomTextStyle.labelMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () {},
                      child: SizedBox(
                        height: totalHeight * 0.08,
                        width: totalWidth * 0.23,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              FluentIcons.sport_hockey_20_filled,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 25,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              "Kabbadi",
                              style:
                                  CustomTextStyle.labelMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () {},
                      child: SizedBox(
                        height: totalHeight * 0.08,
                        width: totalWidth * 0.23,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              FluentIcons.sport_basketball_20_filled,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 25.0,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              "Football",
                              style:
                                  CustomTextStyle.labelMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () {},
                      child: SizedBox(
                        height: totalHeight * 0.08,
                        width: totalWidth * 0.23,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              FluentIcons.sport_baseball_20_filled,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 25,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              "Volleyball",
                              style:
                                  CustomTextStyle.labelMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: Text(
                        "See More",
                        style: CustomTextStyle.labelLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold),
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Popular Turf",
                    style: CustomTextStyle.titleMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "See All",
                    style: CustomTextStyle.titleMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold),
                  )
                ],
              ),
              const SizedBox(height: 15),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    SizedBox(
                      width: screenWidth / 1.2,
                      child: Stack(
                        children: [
                          Container(
                            width: 500,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceDim,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  children: [
                                    SizedBox(
                                      height: 150,
                                      child: CarouselSlider(
                                        options: CarouselOptions(
                                          height: screenHeight * 0.2,
                                          autoPlay: true,
                                          enlargeCenterPage: false,
                                          aspectRatio: 16 / 9,
                                          viewportFraction: 1,
                                        ),
                                        items: [
                                          _buildSliderCard(
                                            "https://www.eye.co.jp/projects/examples/img/commerce/cood07/6_l.jpg",
                                          ),
                                          _buildSliderCard(
                                            "https://www.eye.co.jp/projects/examples/img/commerce/cood07/6_l.jpg",
                                          ),
                                          _buildSliderCard(
                                            "https://www.eye.co.jp/projects/examples/img/commerce/cood07/6_l.jpg",
                                          ),
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      left: 8,
                                      top: 10,
                                      child: Container(
                                        width: 80,
                                        height: 25,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          color: Colors.green,
                                        ),
                                        child: Align(
                                          alignment: Alignment.center,
                                          child: Text(
                                            "Promoted",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 8,
                                      top: 10,
                                      child: Container(
                                        width: 80,
                                        height: 25,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          color: Colors.purple,
                                        ),
                                        child: Align(
                                          alignment: Alignment.center,
                                          child: Text(
                                            "30% OFF",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "HDR Brother Turf",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                          Text(
                                            "₹1200",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            _characterLength(
                                                "17, Lakshimi nagar, Alagappa Naagar"),
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                          Text(
                                            "Available",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              color: Colors.green,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            right: 10,
                            bottom: 56,
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor:
                                  Theme.of(context).colorScheme.surfaceDim,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    favoriteList[0] = !favoriteList[0];
                                  });
                                },
                                child: Icon(
                                  favoriteList[0]
                                      ? FluentIcons.heart_20_filled
                                      : FluentIcons.heart_20_regular,
                                  color: favoriteList[0]
                                      ? Colors.red
                                      : Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    SizedBox(
                      width: screenWidth / 1.2,
                      child: Stack(
                        children: [
                          Container(
                            width: 500,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceDim,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  children: [
                                    SizedBox(
                                      height: 150,
                                      child: CarouselSlider(
                                        options: CarouselOptions(
                                          height: screenHeight * 0.2,
                                          autoPlay: true,
                                          enlargeCenterPage: false,
                                          aspectRatio: 16 / 9,
                                          viewportFraction: 1,
                                        ),
                                        items: [
                                          _buildSliderCard(
                                            "https://www.eye.co.jp/projects/examples/img/commerce/cood07/6_l.jpg",
                                          ),
                                          _buildSliderCard(
                                            "https://www.eye.co.jp/projects/examples/img/commerce/cood07/6_l.jpg",
                                          ),
                                          _buildSliderCard(
                                            "https://www.eye.co.jp/projects/examples/img/commerce/cood07/6_l.jpg",
                                          ),
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      left: 8,
                                      top: 10,
                                      child: Container(
                                        width: 80,
                                        height: 25,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          color: Colors.green,
                                        ),
                                        child: Align(
                                          alignment: Alignment.center,
                                          child: Text(
                                            "Promoted",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 8,
                                      top: 10,
                                      child: Container(
                                        width: 80,
                                        height: 25,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          color: Colors.purple,
                                        ),
                                        child: Align(
                                          alignment: Alignment.center,
                                          child: Text(
                                            "80% OFF",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "SDR Brother Turf",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                          Text(
                                            "₹1500",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            _characterLength("17, Nehru Nagar"),
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                          Text(
                                            "Available",
                                            style: CustomTextStyle.labelLarge(
                                                    context)
                                                .copyWith(
                                              color: Colors.green,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            right: 10,
                            bottom: 56,
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor:
                                  Theme.of(context).colorScheme.surfaceDim,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    favoriteList[1] = !favoriteList[1];
                                  });
                                },
                                child: Icon(
                                  favoriteList[1]
                                      ? FluentIcons.heart_20_filled
                                      : FluentIcons.heart_20_regular,
                                  color: favoriteList[1]
                                      ? Colors.red
                                      : Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Available Turf",
                    style: CustomTextStyle.titleMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "See All",
                    style: CustomTextStyle.titleMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold),
                  )
                ],
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: screenWidth / 0.1,
                child: Stack(
                  children: [
                    Container(
                      width: 550,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceDim,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              SizedBox(
                                height: 150,
                                child: CarouselSlider(
                                  options: CarouselOptions(
                                    height: screenHeight * 0.2,
                                    autoPlay: true,
                                    enlargeCenterPage: false,
                                    aspectRatio: 16 / 9,
                                    viewportFraction: 1,
                                  ),
                                  items: [
                                    _buildSliderCard(
                                      "https://th.bing.com/th/id/OIP.3zgi3rQ53Xn2ClfDoGUwqgAAAA?rs=1&pid=ImgDetMain",
                                    ),
                                    _buildSliderCard(
                                      "https://th.bing.com/th/id/OIP.3zgi3rQ53Xn2ClfDoGUwqgAAAA?rs=1&pid=ImgDetMain",
                                    ),
                                    _buildSliderCard(
                                      "https://th.bing.com/th/id/OIP.3zgi3rQ53Xn2ClfDoGUwqgAAAA?rs=1&pid=ImgDetMain",
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                right: 8,
                                top: 10,
                                child: Container(
                                  width: 80,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    color: Colors.purple,
                                  ),
                                  child: Align(
                                    alignment: Alignment.center,
                                    child: Text(
                                      "Book Now",
                                      style: CustomTextStyle.labelLarge(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "HDR Brother Turf",
                                      style: CustomTextStyle.labelLarge(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                    Text(
                                      "₹1200",
                                      style: CustomTextStyle.labelLarge(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: List.generate(5, (index) {
                                        return const Icon(
                                          FluentIcons.star_20_filled,
                                          color: Colors.yellow,
                                          size: 22,
                                        );
                                      }),
                                    ),
                                    Text(
                                      "Erode Turf",
                                      style: CustomTextStyle.labelLarge(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 56,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor:
                            Theme.of(context).colorScheme.surfaceDim,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              favoriteList[2] = !favoriteList[2];
                            });
                          },
                          child: Icon(
                            favoriteList[2]
                                ? FluentIcons.heart_20_filled
                                : FluentIcons.heart_20_regular,
                            color: favoriteList[2] ? Colors.red : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(
                height: 15,
              ),
              SizedBox(
                width: screenWidth / 0.1,
                child: Stack(
                  children: [
                    Container(
                      width: 550,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceDim,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              SizedBox(
                                height: 150,
                                child: CarouselSlider(
                                  options: CarouselOptions(
                                    height: screenHeight * 0.2,
                                    autoPlay: true,
                                    enlargeCenterPage: false,
                                    aspectRatio: 16 / 9,
                                    viewportFraction: 1,
                                  ),
                                  items: [
                                    _buildSliderCard(
                                      "https://th.bing.com/th/id/OIP.3zgi3rQ53Xn2ClfDoGUwqgAAAA?rs=1&pid=ImgDetMain",
                                    ),
                                    _buildSliderCard(
                                      "https://th.bing.com/th/id/OIP.3zgi3rQ53Xn2ClfDoGUwqgAAAA?rs=1&pid=ImgDetMain",
                                    ),
                                    _buildSliderCard(
                                      "https://th.bing.com/th/id/OIP.3zgi3rQ53Xn2ClfDoGUwqgAAAA?rs=1&pid=ImgDetMain",
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                right: 8,
                                top: 10,
                                child: Container(
                                  width: 80,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    color: Colors.purple,
                                  ),
                                  child: Align(
                                    alignment: Alignment.center,
                                    child: Text(
                                      "Book Now",
                                      style: CustomTextStyle.labelLarge(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "ABC Brother Turf",
                                      style: CustomTextStyle.labelLarge(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                    Text(
                                      "₹800",
                                      style: CustomTextStyle.labelLarge(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: List.generate(5, (index) {
                                        return const Icon(
                                          FluentIcons.star_20_filled,
                                          color: Colors.yellow,
                                          size: 22,
                                        );
                                      }),
                                    ),
                                    Text(
                                      "Salem Turf",
                                      style: CustomTextStyle.labelLarge(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 56,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor:
                            Theme.of(context).colorScheme.surfaceDim,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              favoriteList[3] = !favoriteList[3];
                            });
                          },
                          child: Icon(
                            favoriteList[3]
                                ? FluentIcons.heart_20_filled
                                : FluentIcons.heart_20_regular,
                            color: favoriteList[3] ? Colors.red : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSliderCard(String imagePath) {
    return Stack(
      children: [
        Container(
          width: 360,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            image: DecorationImage(
              image: NetworkImage(imagePath),
              fit: BoxFit.cover,
            ),
          ),
        ),
      ],
    );
  }

  String _characterLength(String text, {int maxLength = 18}) {
    return text.length > maxLength
        ? "${text.substring(0, maxLength)}..."
        : text;
  }
}
