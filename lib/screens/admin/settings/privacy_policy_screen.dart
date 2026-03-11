import 'package:turf/screens/admin/settings/terms_conditions_screen.dart';
import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0.0;
  late AnimationController _floatingController;

  final Map<String, GlobalKey> _sectionKeys = {
    'introduction': GlobalKey(),
    'developer-info': GlobalKey(),
    'data-collection': GlobalKey(),
    'data-usage': GlobalKey(),
    'data-sharing': GlobalKey(),
    'security': GlobalKey(),
    'your-rights': GlobalKey(),
    'retention': GlobalKey(),
    'permissions': GlobalKey(),
    'children': GlobalKey(),
    'international': GlobalKey(),
    'updates': GlobalKey(),
    'compliance': GlobalKey(),
    'contact': GlobalKey(),
  };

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
    final context = _sectionKeys[sectionId]?.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Animated background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _floatingController,
              builder: (context, child) {
                return CustomPaint(
                  painter: FloatingCirclesPainter(_floatingController.value),
                );
              },
            ),
          ),

          // Main content
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildHeader(),
                    _buildTableOfContents(),
                    _buildContent(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),

          // Scroll progress indicator
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 4,
              color: Colors.white.withOpacity(0.1),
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
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 80,
      floating: true,
      pinned: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      leading: IconButton(
        icon: Icon(Icons.arrow_back,
            color: Theme.of(context).colorScheme.onSurface),
        onPressed: () => Navigator.pop(context),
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
              child: const Icon(Icons.security, size: 24),
            ),
            const SizedBox(width: 12),
            Text(
              'Privacy Policy',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                fontFamily: 'Poppins',
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        centerTitle: false,
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 60),
      child: Column(
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Colors.white, Color(0xFF8B5CF6)],
            ).createShader(bounds),
            child: Text(
              'Privacy Policy',
              style: TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
                fontFamily: 'Poppins',
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.1),
              border: Border.all(
                color: const Color(0xFF8B5CF6).withOpacity(0.3),
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Text(
              'Last Updated: August 3, 2025',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 18,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableOfContents() {
    final tocItems = [
      {'id': 'introduction', 'title': 'Introduction'},
      {'id': 'developer-info', 'title': 'Developer Information'},
      {'id': 'data-collection', 'title': 'Data We Collect'},
      {'id': 'data-usage', 'title': 'How We Use Your Data'},
      {'id': 'data-sharing', 'title': 'Data Sharing'},
      {'id': 'security', 'title': 'Data Security'},
      {'id': 'your-rights', 'title': 'Your Rights'},
      {'id': 'retention', 'title': 'Data Retention'},
      {'id': 'permissions', 'title': 'App Permissions'},
      {'id': 'children', 'title': "Children's Privacy"},
      {'id': 'international', 'title': 'International Transfers'},
      {'id': 'updates', 'title': 'Policy Updates'},
      {'id': 'compliance', 'title': 'Compliance'},
      {'id': 'contact', 'title': 'Contact Information'},
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: const Color(0xFF8B5CF6).withOpacity(0.05),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.2),
        ),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.list, color: Color(0xFF8B5CF6)),
              SizedBox(width: 10),
              Text(
                'Table of Contents',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8B5CF6),
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 1,
              crossAxisSpacing: 20,
              mainAxisSpacing: 20,
              childAspectRatio: 6,
            ),
            itemCount: tocItems.length,
            itemBuilder: (context, index) {
              final item = tocItems[index];
              return _TocItem(
                title: item['title']!,
                onTap: () => _scrollToSection(item['id']!),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIntroductionSection(),
          _buildDeveloperInfoSection(),
          _buildDataCollectionSection(),
          _buildDataUsageSection(),
          _buildYourRightsSection(),
          _buildSecuritySection(),
          _buildPermissionsSection(),
          _buildComplianceSection(),
          _buildContactSection(),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String keyId,
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      key: _sectionKeys[keyId],
      margin: const EdgeInsets.only(bottom: 30),
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF8B5CF6), size: 28),
              const SizedBox(width: 15),
              Expanded(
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
            ],
          ),
          const SizedBox(height: 25),
          ...children,
        ],
      ),
    );
  }

  Widget _buildIntroductionSection() {
    return _buildSection(
      keyId: 'introduction',
      title: 'Introduction',
      icon: Icons.info_outline,
      children: [
        _buildParagraph(
          'turf is a digital platform designed exclusively for sports and facility bookings. Our platform enables users to seamlessly book slots, manage reservations, and make secure payments with ease.',
        ),
        const SizedBox(height: 20),
        _buildInfoCard(
          title: 'Legal Basis for Processing',
          content: 'We process your personal data based on:',
          items: [
            'Contractual necessity to provide our booking services',
            'Legitimate interests for service improvement and security',
            'Consent for marketing communications and optional features',
            'Legal obligations for compliance with applicable laws',
          ],
        ),
      ],
    );
  }

  Widget _buildDeveloperInfoSection() {
    return _buildSection(
      keyId: 'developer-info',
      title: 'Developer Information & Contact',
      icon: Icons.business,
      children: [
        _buildInfoCard(
          title: '',
          content: '',
          items: [
            'Company: M/s. Imagivite Technology Private Limited',
            'Address: 64/1, TP Arumugan Nagar, Manguttaipalayam, Seetharampalayam, Tiruchengode, Tamil Nadu 637211',
            'Email: info@imagivite.in',
            'Website: www.imagivite.in',
          ],
          showBullets: false,
        ),
      ],
    );
  }

  Widget _buildDataCollectionSection() {
    return _buildSection(
      keyId: 'data-collection',
      title: 'Data We Collect',
      icon: Icons.storage,
      children: [
        _buildSubsectionTitle('Personal Information'),
        _buildBulletList([
          'Account Information: Name, email address, phone number, residential/business address',
          'User IDs: Unique identifiers for your account',
          'Demographic Information: Age, gender, education (optional, for service enhancement)',
          'Profile Information: User-generated content, preferences, feedback, booking history',
        ]),
        const SizedBox(height: 20),
        _buildSubsectionTitle('Technical Information'),
        _buildBulletList([
          'Device Information: Device ID, operating system, browser type, app version',
          'Usage Information: App interactions, feature usage, session data, booking patterns',
          'Communication Data: Support inquiries, platform communications (excluding SMS/Call logs)',
        ]),
        const SizedBox(height: 20),
        _buildSubsectionTitle('Location Information'),
        _buildWarningCard(
          content: '',
          items: [
            'Manual Location Entry: Users can manually enter their location for facility discovery',
            'IP-based Location: Approximate location derived from IP address for regional services',
          ],
          note:
              'turf does not automatically collect GPS location data or access device location services',
        ),
        const SizedBox(height: 20),
        _buildSubsectionTitle('Financial Information'),
        _buildSuccessCard(
          content: '',
          items: [
            'Payment Data: Processed securely through third-party payment gateways (Razorpay)',
            'Transaction History: Booking records, payment confirmations, refund details',
          ],
          note:
              'We do not store, access, or process complete credit/debit card information',
        ),
      ],
    );
  }

  Widget _buildDataUsageSection() {
    return _buildSection(
      keyId: 'data-usage',
      title: 'How We Use Your Data',
      icon: Icons.analytics_outlined,
      children: [
        _buildSubsectionTitle('Primary Purposes (Core Functionality)'),
        _buildBulletList([
          'Booking Services: Process facility reservations, manage bookings, handle cancellations',
          'Account Management: Create and maintain user accounts, authentication, profile management',
          'Payment Processing: Facilitate secure transactions for booking confirmations',
          'Customer Support: Respond to inquiries, resolve booking issues, provide assistance',
          'Service Communication: Send booking confirmations, updates, service notifications',
        ]),
        const SizedBox(height: 20),
        _buildSubsectionTitle('Secondary Purposes (With Consent)'),
        _buildInfoCard(
          title: '',
          content: '',
          items: [
            'Service Improvement: Analyze usage patterns, enhance app functionality, user experience optimization',
            'Marketing Communications: Promotional emails about new facilities and features (opt-in only)',
            'Analytics: Performance monitoring, crash reporting, usage statistics (anonymized)',
          ],
        ),
        const SizedBox(height: 20),
        _buildSubsectionTitle('Authentication & Verification'),
        _buildSuccessCard(
          content: '',
          items: [
            'OTP Verification: We use SMS Retriever API for One-Time Password verification without requiring SMS read permissions',
            'Phone Verification: Automated verification through secure APIs without accessing SMS inbox',
          ],
          note:
              'turf does not request or require SMS or Call Log permissions for any functionality',
        ),
      ],
    );
  }

  Widget _buildYourRightsSection() {
    return _buildSection(
      keyId: 'your-rights',
      title: 'Your Rights and Controls',
      icon: Icons.verified_user,
      children: [
        _buildSubsectionTitle('Access and Control'),
        _buildBulletList([
          'Data Access: View and download your personal data',
          'Data Correction: Update or correct inaccurate information',
          'Data Deletion: Request deletion of your account and associated data',
          'Data Portability: Export your data in machine-readable format',
          'Communication Preferences: Opt-out of marketing communications',
        ]),
        const SizedBox(height: 20),
        _buildSubsectionTitle('Account Deletion'),
        _buildInfoCard(
          title: '',
          content: 'Users can delete their turf account through:',
          items: [
            'In-App Deletion: Access account settings → Privacy → Delete Account',
            'Web-Based Deletion: Visit the provided Google Form',
            'Email Request: Contact info@imagivite.in with deletion request',
          ],
          additionalInfo: [
            'Data Removal: Complete account and personal data deletion within 30 days',
            'Retention Exceptions: Some data retained for legal compliance (transaction records, fraud prevention)',
          ],
        ),
      ],
    );
  }

  Widget _buildSecuritySection() {
    return _buildSection(
      keyId: 'security',
      title: 'Data Security and Protection',
      icon: Icons.lock_outline,
      children: [
        _buildSubsectionTitle('Security Measures'),
        _buildBulletList([
          'Encryption: All data transmitted uses HTTPS/TLS encryption',
          'Access Controls: Restricted data access on need-to-know basis',
          'Payment Security: PCI DSS compliant payment processing',
          'API Security: Secure integration with SMS Retriever API and WhatsApp API',
          'Regular Audits: Ongoing security assessments and updates',
        ]),
        const SizedBox(height: 20),
        _buildSubsectionTitle('Data Storage'),
        _buildSuccessCard(
          content: '',
          items: [
            'Secure Hosting: Data stored on secure cloud servers with appropriate safeguards',
            'Geographic Protection: Data processing complies with regional privacy laws',
            'Backup Security: Encrypted backup procedures with access controls',
          ],
        ),
      ],
    );
  }

  Widget _buildPermissionsSection() {
    return _buildSection(
      keyId: 'permissions',
      title: 'Permission Usage and Technical Implementation',
      icon: Icons.vpn_key,
      children: [
        _buildSubsectionTitle('Current App Permissions'),
        _buildSuccessCard(
          content:
              'turf requests only the following permissions essential for core functionality:',
          items: [
            'Internet Access: For booking data synchronization and payment processing',
            'Network State: To check connectivity for real-time booking updates',
            'Camera: For profile picture upload (optional, with user consent)',
            'Storage: For saving booking confirmations and app data',
          ],
        ),
        const SizedBox(height: 20),
        _buildSubsectionTitle('Permissions NOT Used'),
        _buildWarningCard(
          content:
              'turf does not request or use the following sensitive permissions:',
          items: [
            'SMS Permissions: READ_SMS, SEND_SMS, RECEIVE_SMS, WRITE_SMS',
            'Call Log Permissions: READ_CALL_LOG, WRITE_CALL_LOG, PROCESS_OUTGOING_CALLS',
            'Location Permissions: ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, ACCESS_BACKGROUND_LOCATION',
          ],
        ),
      ],
    );
  }

  Widget _buildComplianceSection() {
    return _buildSection(
      keyId: 'compliance',
      title: 'Compliance and Regulatory Information',
      icon: Icons.gavel,
      children: [
        _buildSubsectionTitle('Legal Compliance'),
        _buildParagraph('This privacy policy complies with:'),
        _buildBulletList([
          'Google Play Developer Program Policies (2025)',
          'General Data Protection Regulation (GDPR)',
          'California Consumer Privacy Act (CCPA)',
          'Payment Card Industry Data Security Standard (PCI DSS)',
          'Other applicable privacy laws',
        ]),
        const SizedBox(height: 20),
        _buildInfoCard(
          title: 'Google Play Console Compliance',
          content: '',
          items: [
            'Permission Alignment: Privacy policy matches exactly with app manifest permissions',
            'Core Functionality: All data collection aligned with stated app purpose (facility booking)',
            'Prominent Disclosures: All unexpected data usage prominently disclosed',
            'User Control: Comprehensive user rights and control mechanisms provided',
          ],
        ),
      ],
    );
  }

  Widget _buildContactSection() {
    return Container(
      key: _sectionKeys['contact'],
      margin: const EdgeInsets.only(bottom: 30),
      padding: const EdgeInsets.all(20), // Reduced padding
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            'Contact Information',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: 'Poppins',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 15),
          Text(
            'For privacy-related questions, concerns, or requests:',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 16,
              fontFamily: 'Poppins',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            separatorBuilder: (context, index) => const SizedBox(height: 20),
            itemBuilder: (context, index) {
              switch (index) {
                case 0:
                  return _buildContactCard(
                    icon: Icons.email,
                    title: 'Email',
                    content: 'info@imagivite.in',
                  );
                case 1:
                  return _buildContactCard(
                    icon: Icons.location_on,
                    title: 'Address',
                    content:
                        'M/s. Imagivite Technology Private Limited\n64/1, TP Arumugan Nagar, Manguttaipalayam,\nSeetharampalayam, Tiruchengode, Tamil Nadu 637211',
                  );
                case 2:
                  return _buildContactCard(
                    icon: Icons.schedule,
                    title: 'Response Time',
                    content:
                        'We respond to privacy inquiries within 30 days of receipt.',
                  );
                default:
                  return const SizedBox.shrink();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF8B5CF6).withOpacity(0.1),
                const Color(0xFF9932CC).withOpacity(0.05),
              ],
            ),
            border: Border.all(
              color: const Color(0xFF8B5CF6).withOpacity(0.3),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: const Color(0xFF8B5CF6), size: 36),
              const SizedBox(height: 15),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                content,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: 'Poppins',
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubsectionTitle(String title) {
    return Container(
      padding: const EdgeInsets.only(left: 20, bottom: 15),
      decoration: const BoxDecoration(
        border: Border(
          left: BorderSide(color: Color(0xFF8B5CF6), width: 3),
        ),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
          fontFamily: 'Poppins',
        ),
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

  Widget _buildBulletList(List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items.map((item) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '• ',
                style: TextStyle(
                  color: Color(0xFF8B5CF6),
                  fontSize: 20,
                  height: 1.5,
                  fontFamily: 'Poppins',
                ),
              ),
              Expanded(
                child: Text(
                  item,
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSurface,
                    height: 1.6,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String content,
    required List<String> items,
    List<String>? additionalInfo,
    bool showBullets = true,
  }) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF8B5CF6).withOpacity(0.1),
            const Color(0xFF9932CC).withOpacity(0.05),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.3),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
                fontFamily: 'Poppins',
              ),
            ),
          if (title.isNotEmpty) const SizedBox(height: 15),
          if (content.isNotEmpty)
            Text(
              content,
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface,
                height: 1.6,
                fontFamily: 'Poppins',
              ),
            ),
          if (content.isNotEmpty) const SizedBox(height: 10),
          if (showBullets)
            _buildBulletList(items)
          else
            ...items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    item,
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.6,
                      fontFamily: 'Poppins',
                    ),
                  ),
                )),
          if (additionalInfo != null && additionalInfo.isNotEmpty) ...[
            const SizedBox(height: 15),
            ...additionalInfo.map((info) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    info,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.6,
                      fontFamily: 'Poppins',
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildWarningCard({
    required String content,
    required List<String> items,
    String? note,
  }) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFFC107).withOpacity(0.1),
            const Color(0xFFFFEB3B).withOpacity(0.05),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFFFC107).withOpacity(0.3),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (content.isNotEmpty)
            Text(
              content,
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface,
                height: 1.6,
                fontFamily: 'Poppins',
              ),
            ),
          if (content.isNotEmpty) const SizedBox(height: 10),
          _buildBulletList(items),
          if (note != null) ...[
            const SizedBox(height: 15),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Note: ',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontFamily: 'Poppins',
                  ),
                ),
                Expanded(
                  child: Text(
                    note,
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.6,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSuccessCard({
    required String content,
    required List<String> items,
    String? note,
  }) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF4CAF50).withOpacity(0.1),
            const Color(0xFF8BC34A).withOpacity(0.05),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF4CAF50).withOpacity(0.3),
        ),
      ),
    );
  }

  Widget _TocItem({
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF8B5CF6).withOpacity(0.1),
              const Color(0xFF9932CC).withOpacity(0.05),
            ],
          ),
          border: Border.all(
            color: const Color(0xFF8B5CF6).withOpacity(0.3),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.arrow_forward_ios,
              color: Color(0xFF8B5CF6),
              size: 16,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: 'Poppins',
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
