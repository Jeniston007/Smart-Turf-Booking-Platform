import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:math' as math;


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
  
    return GetMaterialApp(
      title: 'Flutter Onboarding Demo',
      theme: ThemeData(
        primarySwatch: Colors.purple,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const OnboardingScreen(),
      getPages: [
        GetPage(name: '/onboarding', page: () => const OnboardingScreen()),
        GetPage(
          name: '/signin',
          page: () => const Scaffold(
            body: Center(child: Text('Sign In Screen')),
          ),
        ),
      ],
    );
  }
}


class ProfileInfo {
  final String assetPath;
  final Alignment initialAlignment;
  final double scale;

  ProfileInfo(this.assetPath, this.initialAlignment, this.scale);
}

class OnboardingData {
  final Widget imageWidget;
  final String title;
  final String subtitle;

  OnboardingData({
    required this.imageWidget,
    required this.title,
    required this.subtitle,
  });
}

class _CurveRandomness {
  final double bendFactor;
  final bool bendDirection;

  _CurveRandomness(this.bendFactor, this.bendDirection);
}


class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late AnimationController _fadeController;
  late AnimationController _bubbleController;

  static const AssetImage _appLogoImage = AssetImage('assets/app_dark.png');

  final List<OnboardingData> _pages = [
    OnboardingData(
      imageWidget: Image.asset('assets/onboarding_1.png', fit: BoxFit.contain),
      title: 'Get Your Game Turf Ready',
      subtitle: 'Book your turf, start playing.',
    ),
    OnboardingData(
      imageWidget: Image.asset('assets/onboarding_2.png', fit: BoxFit.contain),
      title: 'Get into Elite Tournaments',
      subtitle: 'Compete and rule every tournament.',
    ),
    OnboardingData(
      imageWidget: const FloatingNetworkProfiles(),
      title: 'Play Together, Win Together',
      subtitle: 'Invite friends and enjoy games.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    _bubbleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _bubbleController.dispose();
    super.dispose();
  }

  void _skipOnboarding() {
    Get.toNamed('/getstarted');
  }
  
  void _getStarted() {
    if (_currentPage < _pages.length - 1) {
        _pageController.nextPage(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
        );
    } else {
        Get.toNamed('/getstarted');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenHeight = constraints.maxHeight;
          final screenWidth = constraints.maxWidth;
          final isSmallDevice = screenHeight < 700;

          return Stack(
            children: [
              AnimatedBackground(controller: _bubbleController),
              SafeArea(
                child: Column(
                  children: [
                    _buildTopBar(screenWidth),
                    SizedBox(height: screenHeight * (isSmallDevice ? 0.005 : 0.01)),
                    _buildLogoAndTagline(screenHeight, screenWidth, isSmallDevice),
                    _buildPageView(screenHeight),
                  ],
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    height: screenHeight / 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.0),
                          Colors.black.withOpacity(0.9),
                          Colors.black,
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(opacity: animation, child: child);
                          },
                          child: Text(
                            _pages[_currentPage].title,
                            key: ValueKey<int>(_currentPage),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                        ),
                        SizedBox(height: screenHeight * 0.02),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                           transitionBuilder: (child, animation) {
                            return FadeTransition(opacity: animation, child: child);
                          },
                          child: Text(
                            _pages[_currentPage].subtitle,
                            key: ValueKey<int>(_currentPage + 100), 
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFEDD9F9),
                              fontSize: 14,
                              fontFamily: 'Lexend',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        SizedBox(height: screenHeight * 0.04),
                        ElevatedButton(
                           onPressed: _getStarted,
                           style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8400D7),
                                minimumSize: const Size(double.infinity, 50),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                ),
                           ),
                           child: Text(
                                _currentPage == _pages.length - 1 ? "Let's Go!" : "Continue",
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w600,
                                ),
                           ),
                        ),
                        SizedBox(height: screenHeight * 0.03),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_pages.length, (dotIndex) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: _currentPage == dotIndex ? 12.0 : 8.0,
                              height: 8.0,
                              decoration: BoxDecoration(
                                color: _currentPage == dotIndex
                                    ? const Color(0xFF8400D7)
                                    : Colors.white.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            );
                          }),
                        ),
                         SizedBox(height: screenHeight * 0.02),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTopBar(double screenWidth) {
    return FadeTransition(
      opacity: _fadeController,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.05,
          vertical: 8,
        ),
        height: 50,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: _skipOnboarding,
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              ),
              child: const Text(
                "Skip",
                style: TextStyle(
                  color: Color(0xFFEDD9F9),
                  fontSize: 14,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoAndTagline(double screenHeight, double screenWidth, bool isSmallDevice) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, -0.5),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: _fadeController,
        curve: Curves.easeOutCubic,
      )),
      child: FadeTransition(
        opacity: _fadeController,
        child: SizedBox(
          width: screenWidth * 0.7,
          height: screenHeight * (isSmallDevice ? 0.12 : 0.15),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(
                child: Image(
                  image: _appLogoImage,
                  fit: BoxFit.contain,
                ),
              ),
              Positioned(
                bottom: screenHeight * (isSmallDevice ? 0.02 : 0.028),
                child: const Text(
                  'Your Booking Partner',
                  style: TextStyle(
                    color: Color(0xFFD9B0F3),
                    fontSize: 14,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageView(double screenHeight) {
    return Expanded(
      child: PageView.builder(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _currentPage = index;
          });
        },
        itemCount: _pages.length,
        itemBuilder: (context, index) {
          return AnimatedBuilder(
            animation: _pageController,
            builder: (context, child) {
              double value = 1.0;
              if (_pageController.position.haveDimensions) {
                value = (_pageController.page! - index).clamp(-1.0, 1.0);
              } else {
                value = (index == 0) ? 0.0 : 1.0;
              }

              final double horizontalSlide = value * 100;
              final double verticalSlide = value.abs() * 30;
              final double scale = 1.0 - (value.abs() * 0.08);
              final double opacity = (1 - value.abs()).clamp(0.0, 1.0);

              return Transform.translate(
                offset: Offset(horizontalSlide, verticalSlide),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: child,
                  ),
                ),
              );
            },
            child: FractionallySizedBox(
              heightFactor: 0.9,
              child: Align(
                alignment: index < 2 ? const Alignment(0.0, -0.2) : Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 50.0),
                  child: _pages[index].imageWidget,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}


// --- Floating Network Profiles Widget (for the 3rd page) ---

class FloatingNetworkProfiles extends StatefulWidget {
  const FloatingNetworkProfiles({super.key});

  @override
  State<FloatingNetworkProfiles> createState() =>
      _FloatingNetworkProfilesState();
}

class _FloatingNetworkProfilesState extends State<FloatingNetworkProfiles>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late final List<_CurveRandomness> _curveRandomnessList;

  final List<ProfileInfo> _profiles = [
    ProfileInfo('assets/loading_asset.png', const Alignment(0.0, 0.1), 1.0),
    ProfileInfo('assets/profiles/profile_1.png', const Alignment(0.8, -0.15), 0.7),
    ProfileInfo('assets/profiles/profile_2.png', const Alignment(0.6, -0.8), 0.6),
    ProfileInfo('assets/profiles/profile_3.png', const Alignment(-0.8, -0.5), 0.5),
    ProfileInfo('assets/profiles/profile_4.png', const Alignment(-0.9, 0.3), 0.7),
    ProfileInfo('assets/profiles/profile_1.png', const Alignment(-0.5, 0.8), 0.8),
    ProfileInfo('assets/profiles/profile_2.png', const Alignment(0.9, 0.6), 0.5),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _animation = Tween<double>(begin: 0, end: 2 * math.pi).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );

    final random = math.Random();
    final totalCurves = (_profiles.length - 1) + 4;
    _curveRandomnessList = List.generate(totalCurves, (index) {
      return _CurveRandomness(
        random.nextDouble(),
        random.nextBool(),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double smallestDimension =
            math.min(constraints.maxWidth, constraints.maxHeight);
        final center =
            Offset(constraints.maxWidth / 2, constraints.maxHeight / 2 - (constraints.maxHeight * 0.1));

        return Stack(
          children: [
            CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: NetworkPainter(
                profiles: _profiles,
                center: center,
                radius: smallestDimension / 2.5,
                randomnessList: _curveRandomnessList,
              ),
            ),
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Stack(
                  children: _profiles.asMap().entries.map((entry) {
                    final index = entry.key;
                    final profile = entry.value;
                    final radius = smallestDimension / 2.5;
                    final initialX =
                        center.dx + profile.initialAlignment.x * radius;
                    final initialY =
                        center.dy + profile.initialAlignment.y * radius;

                    final speed = 1.0 + (index * 0.15);
                    final floatingOffsetX =
                        math.cos(_animation.value * speed + profile.initialAlignment.x) * 8;
                    final floatingOffsetY =
                        math.sin(_animation.value * speed + profile.initialAlignment.y) * 8;
                    final scalePulse = 1.0 + math.sin(_animation.value * 2 + index) * 0.03;

                    return Positioned(
                      left: initialX -
                          (smallestDimension * 0.15 * profile.scale) +
                          floatingOffsetX,
                      top: initialY -
                          (smallestDimension * 0.15 * profile.scale) +
                          floatingOffsetY,
                      child: Transform.scale(
                        scale: scalePulse,
                        child: Container(
                          width: smallestDimension * 0.3 * profile.scale,
                          height: smallestDimension * 0.3 * profile.scale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF8400D7).withOpacity(0.3),
                                spreadRadius: 3,
                                blurRadius: 15,
                              ),
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                spreadRadius: 2,
                                blurRadius: 10,
                              ),
                            ],
                            image: DecorationImage(
                              image: AssetImage(profile.assetPath),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        );
      },
    );
  }
}


// --- Custom Painter for the network lines ---

class NetworkPainter extends CustomPainter {
  final List<ProfileInfo> profiles;
  final Offset center;
  final double radius;
  final List<_CurveRandomness> randomnessList;

  NetworkPainter({
    required this.profiles,
    required this.center,
    required this.radius,
    required this.randomnessList,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final List<Offset> points = profiles
        .map((p) => Offset(center.dx + p.initialAlignment.x * radius,
            center.dy + p.initialAlignment.y * radius))
        .toList();

    final path = Path();
    int curveIndex = 0;

    void drawCurvedPath(Offset p1, Offset p2) {
      if (curveIndex >= randomnessList.length) return;

      final randomness = randomnessList[curveIndex];
      path.moveTo(p1.dx, p1.dy);

      double midX = (p1.dx + p2.dx) / 2;
      double midY = (p1.dy + p2.dy) / 2;
      double vecX = p2.dx - p1.dx;
      double vecY = p2.dy - p1.dy;
      double distance = math.sqrt(vecX * vecX + vecY * vecY);

      if (distance == 0) return;

      double perpX = -vecY;
      double perpY = vecX;
      double normPerpX = perpX / distance;
      double normPerpY = perpY / distance;
      double bendAmount = distance * (randomness.bendFactor * 0.2 + 0.15);
      if (randomness.bendDirection) {
        bendAmount *= -1;
      }
      double controlX = midX + normPerpX * bendAmount;
      double controlY = midY + normPerpY * bendAmount;

      path.quadraticBezierTo(controlX, controlY, p2.dx, p2.dy);
      curveIndex++;
    }

    final centerPoint = points[0];
    for (int i = 1; i < points.length; i++) {
      drawCurvedPath(centerPoint, points[i]);
    }

    drawCurvedPath(points[3], points[4]);
    drawCurvedPath(points[4], points[5]);
    drawCurvedPath(points[1], points[2]);
    drawCurvedPath(points[2], points[6]);

    void drawDashedPath(Canvas canvas, Path path, Paint paint,
        {double dashWidth = 6, double dashSpace = 4}) {
      final pathMetrics = path.computeMetrics();
      for (final metric in pathMetrics) {
        double distance = 0;
        while (distance < metric.length) {
          canvas.drawPath(
            metric.extractPath(distance, distance + dashWidth),
            paint,
          );
          distance += dashWidth + dashSpace;
        }
      }
    }

    drawDashedPath(canvas, path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


// --- Animated Background Widgets ---

class AnimatedBackground extends StatelessWidget {
  final AnimationController controller;

  const AnimatedBackground({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF4A0072),
            Color(0xFF3D005E),
            Color(0xFF2D004A),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -100,
            right: -100,
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1.0 + math.sin(controller.value * 2 * math.pi) * 0.05,
                  child: child,
                );
              },
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF6A00A8).withOpacity(0.6),
                      const Color(0xFF6A00A8).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            left: -120,
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1.0 + math.sin(controller.value * 2 * math.pi + math.pi) * 0.05,
                  child: child,
                );
              },
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF6A00A8).withOpacity(0.5),
                      const Color(0xFF6A00A8).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ...List.generate(8, (index) {
            return _AnimatedBubble(
              controller: controller,
              index: index,
            );
          }),
        ],
      ),
    );
  }
}

class _AnimatedBubble extends StatelessWidget {
  final AnimationController controller;
  final int index;

  const _AnimatedBubble({
    required this.controller,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final random = math.Random(index);
    final size = 20.0 + random.nextDouble() * 40.0;
    final startPosition = Offset(
      random.nextDouble() * MediaQuery.of(context).size.width,
      random.nextDouble() * MediaQuery.of(context).size.height,
    );
    final speed = 0.5 + random.nextDouble() * 1.5;
    final phase = random.nextDouble() * 2 * math.pi;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final value = controller.value;
        final floatY = math.sin(value * 2 * math.pi * speed + phase) * 25;
        final floatX = math.cos(value * 2 * math.pi * speed + phase) * 20;
        final scale = 1.0 + math.sin(value * 2 * math.pi + phase) * 0.1;
        final opacity = 0.1 + (math.sin(value * 2 * math.pi * speed + phase).abs() * 0.2);

        return Positioned(
          top: startPosition.dy + floatY,
          left: startPosition.dx + floatX,
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF8400D8).withOpacity(opacity),
                    const Color(0xFF8400D8).withOpacity(0.0),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8400D8).withOpacity(0.1),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

