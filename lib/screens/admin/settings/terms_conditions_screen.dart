import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class TermsConditionsScreen extends StatefulWidget {
  const TermsConditionsScreen({super.key});

  @override
  State<TermsConditionsScreen> createState() => _TermsConditionsScreenState();
}

class _TermsConditionsScreenState extends State<TermsConditionsScreen>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0.0;
  late AnimationController _floatingController;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateScrollProgress);
    _floatingController = AnimationController(
      duration: const Duration(seconds: 6),
      vsync: this,
    )..repeat();
  }

  void _updateScrollProgress() {
    if (_scrollController.hasClients) {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.position.pixels;
      setState(() {
        _scrollProgress = (currentScroll / maxScroll).clamp(0.0, 1.0);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _floatingController.dispose();
    super.dispose();
  }

  void _scrollToSection(String sectionId) {
    // Implementation for smooth scrolling to sections
    final context = _sectionKeys[sectionId]?.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  final Map<String, GlobalKey> _sectionKeys = {
    'definitions': GlobalKey(),
    'services': GlobalKey(),
    'obligations': GlobalKey(),
    'charges': GlobalKey(),
    'cancellation': GlobalKey(),
    'intellectual': GlobalKey(),
    'restrictions': GlobalKey(),
    'liability': GlobalKey(),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Animated background
          _buildAnimatedBackground(),

          // Main content
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildHeroSection(),
                    _buildQuickNavigation(),
                    _buildTermsContent(),
                    _buildContactSection(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),

          // Scroll progress indicator
          _buildScrollProgressIndicator(),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _floatingController,
        builder: (context, child) {
          return CustomPaint(
            painter: FloatingCirclesPainter(_floatingController.value),
          );
        },
      ),
    );
  }

  Widget _buildScrollProgressIndicator() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withOpacity(0.1),
              Colors.white.withOpacity(0.1),
            ],
          ),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: _scrollProgress,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFFA855F7)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 80,
      floating: true,
      pinned: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      leading: BackButtonWidget(
        color: Theme.of(context).colorScheme.onSurface, // ← SET TO WHITE
      ),
      flexibleSpace: FlexibleSpaceBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFFA855F7)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.book, size: 24),
            ),
            const SizedBox(width: 12),
            Text(
              'turf',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
        centerTitle: false,
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 60),
      child: Column(
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Colors.white, Color(0xFF8B5CF6)],
            ).createShader(bounds),
            child: Text(
              'Terms & Conditions',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
                fontFamily: 'Poppins',
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Please read these terms carefully before using turf. Your continued use of our platform indicates your acceptance of these terms.',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface,
              height: 1.6,
              fontFamily: 'Poppins',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.1),
              border: Border.all(
                color: const Color(0xFF8B5CF6).withOpacity(0.2),
              ),
              borderRadius: BorderRadius.circular(50),
            ),
            child: const Text(
              'Last Updated: February 08, 2025',
              style: TextStyle(
                color: Color(0xFF8B5CF6),
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickNavigation() {
    final navItems = [
      {'id': 'definitions', 'title': 'I. Definitions'},
      {'id': 'services', 'title': 'II. Services Provided'},
      {'id': 'obligations', 'title': 'III. User Obligations'},
      {'id': 'charges', 'title': 'IV. Data & Network Charges'},
      {'id': 'cancellation', 'title': 'V. Cancellation & Refund'},
      {'id': 'intellectual', 'title': 'VI. Intellectual Property'},
      {'id': 'restrictions', 'title': 'VII. Usage Restrictions'},
      {'id': 'liability', 'title': 'VIII. Liability & Warranties'},
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF1A1A2E).withValues(alpha: 0.4)
            : Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Navigation',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Color(0xFF8B5CF6),
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 20),
          // Use responsive layout instead of GridView
          LayoutBuilder(
            builder: (context, constraints) {
              // Calculate number of columns based on width
              int crossAxisCount = constraints.maxWidth > 600 ? 2 : 1;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: navItems.map((item) {
                  return SizedBox(
                    width: crossAxisCount == 2
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth,
                    child: _NavItem(
                      title: item['title']!,
                      onTap: () => _scrollToSection(item['id']!),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTermsContent() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF1A1A2E).withValues(alpha: 0.4)
            : Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSection(
            key: _sectionKeys['definitions']!,
            title: 'I. Definitions',
            content: _buildDefinitionsContent(),
          ),
          _buildSection(
            key: _sectionKeys['services']!,
            title: 'II. Services Provided by turf',
            content: _buildServicesContent(),
          ),
          _buildSection(
            key: _sectionKeys['obligations']!,
            title: 'III. User Obligations',
            content: _buildObligationsContent(),
          ),
          _buildSection(
            key: _sectionKeys['charges']!,
            title: 'IV. Data & Network Charges',
            content: _buildChargesContent(),
          ),
          _buildSection(
            key: _sectionKeys['cancellation']!,
            title: 'V. Cancellation & Refund Policy',
            content: _buildCancellationContent(),
          ),
          _buildSection(
            key: _sectionKeys['intellectual']!,
            title: 'VI. Intellectual Property Rights',
            content: _buildIntellectualContent(),
          ),
          _buildSection(
            key: _sectionKeys['restrictions']!,
            title: 'VII. Usage Restrictions',
            content: _buildRestrictionsContent(),
          ),
          _buildSection(
            key: _sectionKeys['liability']!,
            title: 'VIII. Disclaimers & Limitation of Liability',
            content: _buildLiabilityContent(),
          ),
          _buildAccountTerminationSection(),
          _buildGoverningLawSection(),
        ],
      ),
    );
  }

// Add missing section content
  Widget _buildChargesContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildParagraph(
          'You are responsible for all data and network charges incurred while using the turf platform.',
        ),
        const SizedBox(height: 15),
        _buildHighlightBox(
          title: 'Important Notice:',
          content:
              'turf is not liable for any costs related to internet connectivity, mobile data usage, or network charges required to access our services.',
        ),
        const SizedBox(height: 15),
        _buildListItem('', 'Check with your service provider for data rates'),
        _buildListItem(
            '', 'WiFi usage recommended for data-intensive features'),
        _buildListItem('', 'Video content may consume significant data'),
      ],
    );
  }

  Widget _buildSection({
    required GlobalKey key,
    required String title,
    required Widget content,
  }) {
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 50),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: const Color(0xFF8B5CF6).withOpacity(0.3),
                  width: 2,
                ),
              ),
            ),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Color(0xFF8B5CF6),
                fontFamily: 'Poppins',
              ),
            ),
          ),
          const SizedBox(height: 20),
          content,
        ],
      ),
    );
  }

  Widget _buildDefinitionsContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildParagraph(
          "The terms 'User,' 'you,' or 'your' refer to any individual who accesses or uses the Platform for purposes such as browsing, booking, sharing, displaying, hosting, publishing, transacting, or uploading information.",
        ),
        const SizedBox(height: 15),
        _buildHighlightBox(
          title: 'turf Platform:',
          content:
              'Operated by M/s. Imagivite Technology Private Limited, registered under the Companies Act, 2013, with registered office at 64/1, TP Arumugan Nagar, Manguttaipalayam, Seetharampalayam, Tiruchengode, Tamil Nadu 637211.',
        ),
        const SizedBox(height: 15),
        _buildParagraph(
          'These Terms of Service, together with our Privacy Policy, constitute the complete agreement between you and turf regarding the use of the Platform.',
        ),
      ],
    );
  }

  Widget _buildServicesContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubsection(
          'Customized User Experience',
          'turf enhances your experience by using the information you provide to display relevant content, such as posts, events, venues, and activity centers that align with your interests.',
        ),
        _buildSubsection(
          'Building Connections',
          'Our platform helps you connect with individuals, groups, businesses, and organizations. Based on your preferences, turf suggests relevant opportunities, events, and tournaments happening near you.',
        ),
        _buildHighlightBox(
          title: 'Venue Reservations',
          content:
              'turf enables users to seamlessly book sports facilities, activity centers, and other event spaces. A service fee (inclusive of applicable taxes) may apply based on booking duration, demand, and seasonal trends.',
        ),
        const SizedBox(height: 15),
        _buildSubsection(
          'Interactive Social Features',
          'Users can engage with the community by sharing photos, videos, and stories. turf also allows direct messaging and discovering groups within the platform.',
        ),
      ],
    );
  }

  Widget _buildObligationsContent() {
    return Column(
      children: [
        _buildListItem(
          'Account Security:',
          'You must maintain the confidentiality of your login credentials and are responsible for all activities under your account.',
        ),
        _buildListItem(
          'Account Activity:',
          'You bear full responsibility for all actions taken under your account. Report any unauthorized access immediately.',
        ),
        _buildListItem(
          'Communication Consent:',
          'By creating an account, you consent to receive updates and notifications regarding platform services.',
        ),
      ],
    );
  }

  Widget _buildCancellationContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHighlightBox(
          title: 'Important:',
          content:
              'All bookings are subject to specific cancellation terms displayed at checkout. Please review carefully before confirming your booking.',
        ),
        const SizedBox(height: 20),
        _buildSubsection(
          'Booking Cancellation',
          'Users may cancel bookings only within the allowed timeframe as defined by the venue operator (typically 6-24 hours before booking time).',
        ),
        const Text(
          'Refund Processing',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'Poppins',
          ),
        ),
        const SizedBox(height: 15),
        _buildListItem('',
            'Refunds processed within 5-7 business days for eligible cancellations'),
        _buildListItem('', 'Amount credited back to original payment method'),
        _buildListItem('', 'No refunds for late cancellations or no-shows'),
      ],
    );
  }

  Widget _buildIntellectualContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildParagraph(
          'turf is the exclusive owner of all intellectual property rights related to our services, including copyrights, trademarks, service marks, logos, and other proprietary rights.',
        ),
        const SizedBox(height: 15),
        _buildHighlightBox(
          title: 'Protection Notice:',
          content:
              'You are prohibited from using framing techniques, removing copyright notices, or unauthorized modification of our content.',
        ),
        const SizedBox(height: 15),
        _buildListItem(
            '', 'Respect and safeguard our intellectual property rights'),
        _buildListItem('', 'No unauthorized use of turf trademarks or logos'),
        _buildListItem(
            '', 'Linking permitted if your site contains appropriate content'),
      ],
    );
  }

  Widget _buildRestrictionsContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildParagraph(
            'You are prohibited from using turf for content or activities that are:'),
        const SizedBox(height: 15),
        _buildListItem(
            '', 'Harmful, abusive, harassing, defamatory, or inappropriate'),
        _buildListItem('', 'Promoting illegal activities or violating laws'),
        _buildListItem('',
            'Infringing on third-party rights or spreading false information'),
        _buildListItem(
            '', 'Impersonating others or engaging in fraudulent activities'),
        _buildListItem('', 'Attempting to hack or disrupt platform security'),
        _buildListItem('', 'Using bots or automated scripts for manipulation'),
      ],
    );
  }

  Widget _buildLiabilityContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHighlightBox(
          title: 'Service Disclaimer:',
          content:
              'turf services are provided "as is" and "as available" without warranties of any kind.',
        ),
        const SizedBox(height: 20),
        const Text(
          'We Are Not Responsible For:',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'Poppins',
          ),
        ),
        const SizedBox(height: 15),
        _buildListItem('', 'Errors, inaccuracies, or omissions in content'),
        _buildListItem('', 'Device damage or data loss from platform use'),
        _buildListItem(
            '', 'Interactions with other users or third-party venues'),
        _buildListItem('', 'Transactions between users and service providers'),
        const SizedBox(height: 20),
        _buildSubsection(
          'Liability Limitation',
          "turf's total liability shall not exceed the amount you have paid for services in the six months preceding any claim.",
        ),
      ],
    );
  }

  Widget _buildAccountTerminationSection() {
    return _buildSection(
      key: GlobalKey(),
      title: 'XII. Account Termination',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSubsection(
            'User-Initiated Deletion',
            'You may terminate your account at any time by logging out, uninstalling the app, and ceasing platform use.',
          ),
          _buildHighlightBox(
            title: 'Platform-Initiated Suspension',
            content:
                'We reserve the right to suspend or terminate access for Terms violations or extended inactivity, with immediate effect and without prior notice.',
          ),
        ],
      ),
    );
  }

  Widget _buildGoverningLawSection() {
    return _buildSection(
      key: GlobalKey(),
      title: 'XV. Governing Law',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildParagraph(
            'These Terms shall be governed by the laws of India. Any legal disputes shall be subject to the jurisdiction of courts located within India.',
          ),
          const SizedBox(height: 15),
          _buildHighlightBox(
            title: 'Legal Action Timeline:',
            content:
                'Any legal action must be initiated within one (1) month from when the issue first arises, or rights will be forfeited.',
          ),
        ],
      ),
    );
  }

  Widget _buildSubsection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface,
              height: 1.8,
              fontFamily: 'Poppins',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        color: Theme.of(context).colorScheme.onSurface,
        height: 1.8,
        fontFamily: 'Poppins',
      ),
    );
  }

  Widget _buildHighlightBox({required String title, required String content}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF8B5CF6).withOpacity(0.1),
            const Color(0xFFA855F7).withOpacity(0.1),
          ],
        ),
        border: const Border(
          left: BorderSide(color: Color(0xFF8B5CF6), width: 4),
        ),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$title ',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface,
                fontFamily: 'Poppins',
              ),
            ),
            TextSpan(
              text: content,
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface,
                height: 1.8,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListItem(String title, String content) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '→',
            style: TextStyle(
              color: Color(0xFF8B5CF6),
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  if (title.isNotEmpty)
                    TextSpan(
                      text: '$title ',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  TextSpan(
                    text: content,
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.6,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactSection() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF8B5CF6).withOpacity(0.1),
            const Color(0xFFA855F7).withOpacity(0.05),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.2),
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            'Questions About These Terms?',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: 'Poppins',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 15),
          Text(
            'If you have any questions or concerns about these Terms and Conditions, please don\'t hesitate to reach out to our support team.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 16,
              fontFamily: 'Poppins',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 25),
          // ElevatedButton(
          //   onPressed: () {},
          //   style: ElevatedButton.styleFrom(
          //     padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
          //     backgroundColor: Colors.transparent,
          //     shape: RoundedRectangleBorder(
          //       borderRadius: BorderRadius.circular(50),
          //     ),
          //   ),
          //   child: Ink(
          //     decoration: BoxDecoration(
          //       gradient: const LinearGradient(
          //         colors: [Color(0xFF8B5CF6), Color(0xFFA855F7)],
          //       ),
          //       borderRadius: BorderRadius.circular(50),
          //     ),
          //     child: Container(
          //       padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
          //       child: const Text(
          //         'Contact Support',
          //         style: TextStyle(
          //           color: Colors.white,
          //           fontWeight: FontWeight.w600,
          //           fontSize: 16,
          //           fontFamily: 'Poppins',
          //         ),
          //       ),
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final String title;
  final VoidCallback onTap;

  const _NavItem({
    required this.title,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _isHovered
                ? const Color(0xFF8B5CF6).withOpacity(0.1)
                : Colors.white.withOpacity(0.05),
            border: Border.all(
              color: _isHovered
                  ? const Color(0xFF8B5CF6).withOpacity(0.3)
                  : Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.4),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          transform: Matrix4.translationValues(_isHovered ? 5 : 0, 0, 0),
          child: Row(
            children: [
              Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: _isHovered ? FontWeight.w600 : FontWeight.w500,
                    fontFamily: 'Poppins',
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FloatingCirclesPainter extends CustomPainter {
  final double animationValue;

  FloatingCirclesPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF8B5CF6), Color(0xFFA855F7)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    // Circle 1
    final offset1 = Offset(
      size.width * 0.9,
      size.height * 0.1 + math.sin(animationValue * 2 * math.pi) * 20,
    );
    canvas.drawCircle(
        offset1, 100, paint..color = const Color(0xFF8B5CF6).withOpacity(0.1));

    // Circle 2
    final offset2 = Offset(
      size.width * 0.15,
      size.height * 0.8 + math.sin((animationValue + 0.33) * 2 * math.pi) * 20,
    );
    canvas.drawCircle(
        offset2, 75, paint..color = const Color(0xFFA855F7).withOpacity(0.05));

    // Circle 3
    final offset3 = Offset(
      size.width * 0.8,
      size.height * 0.6 + math.sin((animationValue + 0.66) * 2 * math.pi) * 20,
    );
    canvas.drawCircle(
        offset3, 50, paint..color = const Color(0xFF8B5CF6).withOpacity(0.08));
  }

  @override
  bool shouldRepaint(FloatingCirclesPainter oldDelegate) => true;
}
