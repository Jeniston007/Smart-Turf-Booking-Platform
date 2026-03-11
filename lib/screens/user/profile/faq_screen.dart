import 'dart:ui';
import 'package:turf/theme/app_color.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';

// A simple data model for our FAQ items.
class FaqItem {
  FaqItem({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;
}

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> with TickerProviderStateMixin {
  // List of dummy FAQs for the booking app.
  final List<FaqItem> _faqs = [
    FaqItem(
      question: 'How do I make a booking?',
      answer:
          'To make a booking, simply browse our services, select the one you need, choose a convenient date and time from the available slots, and confirm your appointment. You will receive a confirmation email and a notification in the app once done.',
    ),
    FaqItem(
      question: 'Can I cancel or reschedule my booking?',
      answer:
          'Yes, you can. Navigate to the "My Bookings" section, select the booking you wish to change, and you will find options to either cancel or reschedule. Please be aware of our cancellation policy, which may apply based on how close to the appointment time you cancel.',
    ),
    FaqItem(
      question: 'What payment methods are accepted?',
      answer:
          'We accept a wide range of payment methods for your convenience, including major credit cards (Visa, MasterCard, American Express), debit cards, and popular digital wallets like Google Pay and Apple Pay.',
    ),
    FaqItem(
      question: 'How can I view my booking history?',
      answer:
          'Your complete booking history is available in your profile under the "My Bookings" tab. There, you can view details of all your past, current, and upcoming appointments.',
    ),
    FaqItem(
      question: 'Is my personal and payment information secure?',
      answer:
          'Absolutely. We prioritize your security. Our platform uses industry-standard SSL encryption and secure payment gateways to ensure that all your personal and payment information is kept safe and confidential.',
    ),
    FaqItem(
      question: 'Who should I contact if I have an issue with a service?',
      answer:
          'If you have any issues with a service you received, you can contact our customer support team directly through the "Help" section in the app. We are available 24/7 to assist you and resolve any concerns.',
    ),
  ];

  late List<bool> _expandedStates;
  late List<AnimationController> _controllers;

  @override
  void initState() {
    super.initState();
    _expandedStates = List<bool>.filled(_faqs.length, false);
    _controllers = List.generate(
      _faqs.length,
      (index) => AnimationController(
        duration: const Duration(milliseconds: 400),
        vsync: this,
      ),
    );
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        leading: Center(
          child: Container(
            margin: const EdgeInsets.only(left: 12.0),
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(
              color: AppColors.tertiary3,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: const BackButtonWidget(
              color: Colors.white,
            ),
          ),
        ),
        elevation: 0,
        centerTitle: true,
        title: Text(
          'FAQ',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 24.0,
            fontFamily: 'Poppins',
          ),
        ),
      ),
      body: Stack(
        children: [
          // Base solid dark background
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
          ),
          // Gradient overlays on specific areas
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: Theme.of(context).brightness == Brightness.dark
                      ? [
                          const Color(0xFF972DDB).withOpacity(0.35),
                          const Color(0xFF972DDB).withOpacity(0.0),
                        ]
                      : [
                          const Color.fromARGB(255, 255, 255, 255)
                              .withOpacity(0.25),
                          const Color.fromARGB(255, 255, 255, 255)
                              .withOpacity(0.0),
                        ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            right: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: Theme.of(context).brightness == Brightness.dark
                      ? [
                          const Color(0xFF972DDB).withOpacity(0.35),
                          const Color(0xFF972DDB).withOpacity(0.0),
                        ]
                      : [
                          const Color.fromARGB(255, 255, 255, 255)
                              .withOpacity(0.25),
                          const Color.fromARGB(255, 255, 255, 255)
                              .withOpacity(0.0),
                        ],
                ),
              ),
            ),
          ),
          // Main content
          ListView.builder(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
            itemCount: _faqs.length,
            itemBuilder: (context, index) {
              final item = _faqs[index];
              final isExpanded = _expandedStates[index];
              final controller = _controllers[index];

              return Container(
                margin: const EdgeInsets.only(bottom: 16.0),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _expandedStates[index] = !_expandedStates[index];
                      if (_expandedStates[index]) {
                        controller.forward();
                      } else {
                        controller.reverse();
                      }
                    });
                  },
                  child: Column(
                    children: [
                      // Question Container with Ultra-Transparent Liquid Glass
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16.0),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18.0,
                              vertical: 18.0,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.12),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 20,
                                  spreadRadius: 0,
                                  offset: const Offset(0, 8),
                                ),
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.05),
                                  blurRadius: 30,
                                  spreadRadius: -5,
                                  offset: const Offset(0, -2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.question,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 15.5,
                                      fontFamily: 'Poppins',
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 16.0),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12.0),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                        sigmaX: 12, sigmaY: 12),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 400),
                                      width: 50.0,
                                      height: 50.0,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.08),
                                        borderRadius:
                                            BorderRadius.circular(12.0),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.15),
                                          width: 1.0,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                Colors.white.withOpacity(0.05),
                                            blurRadius: 15,
                                            spreadRadius: -3,
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: RotationTransition(
                                          turns:
                                              Tween<double>(begin: 0, end: 0.5)
                                                  .animate(controller),
                                          child: Icon(
                                            Icons.add,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            size: 26.0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Answer Container with Ultra-Transparent Liquid Glass
                      SizeTransition(
                        sizeFactor: CurvedAnimation(
                          parent: controller,
                          curve: Curves.easeInOutCubic,
                        ),
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.85, end: 1.0).animate(
                            CurvedAnimation(
                              parent: controller,
                              curve: Curves.easeInOutCubic,
                            ),
                          ),
                          child: FadeTransition(
                            opacity: Tween<double>(begin: 0, end: 1).animate(
                              CurvedAnimation(
                                parent: controller,
                                curve: Curves.easeInOutCubic,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14.0),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                                child: Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(top: 8.0),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18.0,
                                    vertical: 16.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.04),
                                    borderRadius: BorderRadius.circular(14.0),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.1),
                                      width: 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 15,
                                        spreadRadius: 0,
                                        offset: const Offset(0, 4),
                                      ),
                                      BoxShadow(
                                        color: Colors.white.withOpacity(0.03),
                                        blurRadius: 20,
                                        spreadRadius: -5,
                                        offset: const Offset(0, -1),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    item.answer,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      height: 1.6,
                                      fontSize: 14.0,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
