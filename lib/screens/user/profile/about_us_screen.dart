import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';

class AboutUsScreen extends StatefulWidget {
  const AboutUsScreen({super.key});

  @override
  State<AboutUsScreen> createState() => _AboutUsScreenState();
}

class _AboutUsScreenState extends State<AboutUsScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _slideLeftController;
  late AnimationController _slideRightController;
  late AnimationController _impactFadeController;
  late AnimationController _madeWithPassionController;
  late AnimationController _socialController;
  late AnimationController _versionController;
  late ScrollController _impactScrollController;

  @override
  void initState() {
    super.initState();

    // Initialize animation controllers with staggered timing
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _slideLeftController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );

    _slideRightController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );

    _impactFadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _madeWithPassionController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _socialController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );

    _versionController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _impactScrollController = ScrollController();

    // Start animations with stagger
    _fadeController.forward();
    _scaleController.forward();

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _slideLeftController.forward();
        _slideRightController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        _impactFadeController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        _madeWithPassionController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) {
        _socialController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 1300), () {
      if (mounted) {
        _versionController.forward();
      }
    });

    // Auto-scroll impact cards smoothly
    _autoScrollImpactCards();
  }

  void _autoScrollImpactCards() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _impactScrollController.hasClients) {
        final maxScroll = _impactScrollController.position.maxScrollExtent;

        Future.doWhile(() async {
          if (!mounted || !_impactScrollController.hasClients) return false;

          await Future.delayed(const Duration(milliseconds: 50));

          double nextOffset = _impactScrollController.offset + 2;

          if (nextOffset >= maxScroll * 0.5) {
            _impactScrollController.jumpTo(0);
            nextOffset = 2;
          }

          _impactScrollController.animateTo(
            nextOffset,
            duration: const Duration(milliseconds: 50),
            curve: Curves.linear,
          );

          return true;
        });
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    _slideLeftController.dispose();
    _slideRightController.dispose();
    _impactFadeController.dispose();
    _madeWithPassionController.dispose();
    _socialController.dispose();
    _versionController.dispose();
    _impactScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 40),
            _buildLogoSection(),
            const SizedBox(height: 40),
            _buildAboutCard(),
            const SizedBox(height: 20),
            _buildVisionCard(),
            const SizedBox(height: 20),
            _buildMissionCard(),
            const SizedBox(height: 40),
            _buildImpactSection(),
            const SizedBox(height: 40),
            _buildMadeWithPassion(),
            const SizedBox(height: 24),
            // _buildSocialMediaRow(),
            // const SizedBox(height: 24),
            _buildVersionInfo(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      leading: _buildStyledBackButton(),
      elevation: 0,
      centerTitle: true,
      title: Text(
        'About Us',
        style: CustomTextStyle.titleMedium(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.bold,
          fontSize: 24,
          fontFamily: 'Poppins',
        ),
      ),
      toolbarHeight: 60,
    );
  }

  Widget _buildStyledBackButton() {
    return Container(
      margin: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF972DDB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF972DDB),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF972DDB).withOpacity(0.4),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      height: 40, // Reduced height
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(50),
          child: const Icon(
            Icons.arrow_back,
            color: Colors.white,
            size: 25,
          ),
        ),
      ),
    );
  }

  Widget _buildLogoSection() {
    return FadeTransition(
      opacity: _fadeController,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.8, end: 1.0).animate(
          CurvedAnimation(parent: _scaleController, curve: Curves.easeOut),
        ),
        child: Column(
          children: [
            RichText(
              text: TextSpan(
                children: [
                  const TextSpan(
                    text: 'B',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  TextSpan(
                    text: 'ookyMet',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.sports_tennis,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Your Sports Booking Partner',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Connecting players, booking\nmade simple.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 16,
                  height: 1.5,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutCard() {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(-1, 0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: _slideLeftController, curve: Curves.easeOut),
      ),
      child: _buildInfoCard(
        icon: Icons.info_outline,
        title: 'About Us',
        description:
            'Our platform connects players to nearby turfs instantly, making booking simple, fast, and fun — so every match starts with ease, excitement, and confidence.',
        gradient: const LinearGradient(
          colors: [Color(0xFF8400D8), Color(0xFF460072)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  Widget _buildVisionCard() {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: _slideRightController, curve: Curves.easeOut),
      ),
      child: _buildInfoCard(
        icon: Icons.visibility,
        title: 'Our Vision',
        description:
            'Our vision is to revolutionize the way players book turfs by creating a seamless, smart, and accessible sports experience for everyone, everywhere.',
        gradient: const LinearGradient(
          colors: [Color(0xFF0CE4D9), Color(0xFF005772)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  Widget _buildMissionCard() {
    return FadeTransition(
      opacity: _fadeController,
      child: _buildInfoCard(
        icon: Icons.table_chart,
        title: 'Our Mission',
        description:
            'Our mission is to simplify turf booking through smart technology, giving every player easy access to the perfect ground anytime, anywhere.',
        gradient: const LinearGradient(
          colors: [Color(0xFFDEB100), Color(0xFF675900)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String description,
    required Gradient gradient,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              description,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.6,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImpactSection() {
    const impactItems = [
      _ImpactData(
        icon: Icons.location_city,
        value: '15+',
        label: 'Cities\nCovered',
        gradient: LinearGradient(
          colors: [Color(0xFF73E54D), Color(0xFF181818)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      _ImpactData(
        icon: Icons.star,
        value: '5k+',
        label: 'Ratings &\nReviews',
        gradient: LinearGradient(
          colors: [Color(0xFFFF4753), Color(0xFF181818)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      _ImpactData(
        icon: Icons.download,
        value: '50K+',
        label: 'Downloads',
        gradient: LinearGradient(
          colors: [Color(0xFFFF6DDF), Color(0xFF181818)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      _ImpactData(
        icon: Icons.sports_basketball,
        value: '100K+',
        label: 'Active\nUsers',
        gradient: LinearGradient(
          colors: [Color(0xFFFFB74D), Color(0xFF181818)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      _ImpactData(
        icon: Icons.trending_up,
        value: '200+',
        label: 'Turfs\nListed',
        gradient: LinearGradient(
          colors: [Color(0xFF0CE4D9), Color(0xFF181818)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      _ImpactData(
        icon: Icons.people,
        value: '1M+',
        label: 'Total\nBookings',
        gradient: LinearGradient(
          colors: [Color(0xFF8400D8), Color(0xFF181818)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    ];

    return FadeTransition(
      opacity: _impactFadeController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.5),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: _impactFadeController, curve: Curves.easeOut),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.flash_on,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Our Impact',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 160,
              child: ListView.builder(
                controller: _impactScrollController,
                scrollDirection: Axis.horizontal,
                itemCount: impactItems.length * 3,
                itemBuilder: (context, index) {
                  final item = impactItems[index % impactItems.length];
                  return _buildImpactCard(
                    icon: item.icon,
                    value: item.value,
                    label: item.label,
                    gradient: item.gradient,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImpactCard({
    required IconData icon,
    required String value,
    required String label,
    required Gradient gradient,
  }) {
    return Container(
      width: 140,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              height: 1.2,
              fontFamily: 'Poppins',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMadeWithPassion() {
    return FadeTransition(
      opacity: _madeWithPassionController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
              parent: _madeWithPassionController, curve: Curves.easeOut),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Made with passion by the\nturf team',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 13,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSocialMediaRow() {
    return FadeTransition(
      opacity: _socialController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: _socialController, curve: Curves.easeOut),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSocialIcon(Icons.camera_alt),
            const SizedBox(width: 20),
            _buildSocialIcon(Icons.close),
            const SizedBox(width: 20),
            _buildSocialIcon(Icons.email),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }

  Widget _buildVersionInfo() {
    return FadeTransition(
      opacity: _versionController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: _versionController, curve: Curves.easeOut),
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Text(
              '© 2025 turf. All rights reserved.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 12,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImpactData {
  final IconData icon;
  final String value;
  final String label;
  final Gradient gradient;

  const _ImpactData({
    required this.icon,
    required this.value,
    required this.label,
    required this.gradient,
  });
}
