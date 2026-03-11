import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

// ignore: must_be_immutable
class TournametScreen extends StatefulWidget {
  TournametScreen({super.key, required this.turfDocid});
  DocumentSnapshot? turfDocid;

  @override
  State<TournametScreen> createState() => _TournametScreenState();
}

class _TournametScreenState extends State<TournametScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 1.0, curve: Curves.easeIn),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOutQuad),
      ),
    );

    // Start animation after build
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButton(
          color: Colors.white,
        ),
        title: Text(
          "Tournaments",
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: _buildComingSoonCard(context),
            ),
          ),
        ),
      ),
      //Column(
      //   children: [
      //     Padding(
      //       padding: const EdgeInsets.all(16.0),
      //       child: Row(
      //         children: [
      //           Expanded(
      //             child: Card(
      //               elevation: 2,
      //               child: InkWell(
      //                 onTap: () {
      //                   Get.to(
      //                     () => OwnerTournamentListScreen(
      //                       turfId: widget.turfDocid!.id,
      //                     ),
      //                   );
      //                 },
      //                 child: Padding(
      //                   padding: const EdgeInsets.symmetric(vertical: 20),
      //                   child: Column(
      //                     mainAxisSize: MainAxisSize.min,
      //                     children: [
      //                       const Icon(Icons.create, size: 32),
      //                       const SizedBox(height: 8),
      //                       Text(
      //                         "Created Tournaments",
      //                         style:
      //                             CustomTextStyle.bodyMedium(context).copyWith(
      //                           color: Theme.of(context).colorScheme.onSurface,
      //                         ),
      //                       ),
      //                     ],
      //                   ),
      //                 ),
      //               ),
      //             ),
      //           ),
      //           const SizedBox(width: 16),
      //           Expanded(
      //             child: Card(
      //               elevation: 2,
      //               child: InkWell(
      //                 onTap: () {
      //                   Get.to(
      //                     () => OwnerEventList(
      //                       turfId: widget.turfDocid!.id,
      //                     ),
      //                   );
      //                 },
      //                 child: Padding(
      //                   padding: const EdgeInsets.symmetric(vertical: 20),
      //                   child: Column(
      //                     mainAxisSize: MainAxisSize.min,
      //                     children: [
      //                       const Icon(Icons.how_to_reg, size: 32),
      //                       const SizedBox(height: 8),
      //                       Text(
      //                         "Register Tournaments",
      //                         style:
      //                             CustomTextStyle.bodyMedium(context).copyWith(
      //                           color: Theme.of(context).colorScheme.onSurface,
      //                         ),
      //                       ),
      //                     ],
      //                   ),
      //                 ),
      //               ),
      //             ),
      //           ),
      //         ],
      //       ),
      //     ),
      //     Padding(
      //       padding: const EdgeInsets.symmetric(horizontal: 8),
      //       child: Row(
      //         children: [
      //           Expanded(
      //             child: Card(
      //               elevation: 2,
      //               child: InkWell(
      //                 onTap: () {
      //                   Get.to(() => TurfAnalysisScreen(
      //                         turfId: widget.turfDocid!.id,
      //                       ));
      //                 },
      //                 child: Padding(
      //                   padding: const EdgeInsets.symmetric(
      //                       vertical: 15, horizontal: 8),
      //                   child: Text(
      //                     "Revenue Analytics",
      //                     style: CustomTextStyle.bodyMedium(context).copyWith(
      //                       color: Theme.of(context).colorScheme.onSurface,
      //                     ),
      //                   ),
      //                 ),
      //               ),
      //             ),
      //           ),
      //         ],
      //       ),
      //     ),
      //   ],
      // ),
    );
  }

  Widget _buildComingSoonCard(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: colors.outline.withOpacity(0.2),
          width: 1,
        ),
      ),
      color: colors.surface,
      margin: const EdgeInsets.all(24),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.hourglass_top_rounded,
              size: 64,
              color: colors.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Coming in Next Version',
              style: CustomTextStyle.headlineSmall(context).copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'The Tournament feature is currently in development and will be available in the next update.',
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _buildVersionProgress(context),
          ],
        ),
      ),
    );
  }
}

Widget _buildVersionProgress(BuildContext context) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  return Column(
    children: [
      LinearProgressIndicator(
        value: 0.65,
        backgroundColor: colors.surfaceContainerHighest,
        color: colors.primary,
        minHeight: 8,
        borderRadius: BorderRadius.circular(4),
      ),
      const SizedBox(height: 8),
      Text(
        'Version 2.0 (70% complete)',
        style: CustomTextStyle.labelSmall(context).copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    ],
  );
}
