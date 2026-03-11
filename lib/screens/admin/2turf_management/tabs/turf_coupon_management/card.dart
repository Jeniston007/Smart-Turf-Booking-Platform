import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:turf/theme/app_color.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/6Marking_Promotion/company_coupon_management/coupon_add_screen.dart';
import 'package:turf/theme/app_text_theme.dart';

class CouponTemplate extends StatefulWidget {
  final Coupon currentCouupon;
  final bool isDesktop;

  const CouponTemplate({
    super.key,
    required this.currentCouupon,
    required this.isDesktop,
    required void Function() onDelete,
  });

  @override
  State<CouponTemplate> createState() => _CouponTemplateState();
}

class _CouponTemplateState extends State<CouponTemplate> {
  final CouponService _couponService = CouponService();
  bool _isHovered = false;

  void _showConfirmationDialog({
    required String title,
    required String message,
    required String actionText,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          title,
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: Text(
          message,
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              onConfirm();
              Navigator.pop(context);
            },
            child: Text(
              actionText,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isActive = !widget.currentCouupon.isDeactivate;
    final cardWidth = widget.isDesktop ? 280.0 : 220.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: EdgeInsets.all(widget.isDesktop ? 8.0 : 4.0),
        width: cardWidth,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Coupon Header
              Container(
                height: widget.isDesktop ? 80 : 70,
                color: AppColors.tertiary3,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.center,
                      child: Text(
                        widget.currentCouupon.couponName,
                        style: CustomTextStyle.titleMedium(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_vert,
                          color: Colors.white,
                        ),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit,
                                  color: colorScheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Edit',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () => Get.to(
                              () => AddUpdateCouponScreen(
                                coupon: widget.currentCouupon,
                              ),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete,
                                  color: colorScheme.error,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Delete',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () => _showConfirmationDialog(
                              title: 'Delete Coupon',
                              message:
                                  'Are you sure you want to delete this coupon?',
                              actionText: 'Delete',
                              onConfirm: () => _couponService.deleteCoupon(
                                widget.currentCouupon.docId!.id,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Coupon Body
              Container(
                height: 150,
                padding: const EdgeInsets.all(8),
                color: colorScheme.surfaceContainer,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Coupon Code
                    Row(
                      children: [
                        Icon(
                          Icons.local_offer,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.currentCouupon.couponCode,
                            style: CustomTextStyle.bodyLarge(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Created By
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 18,
                          color: colorScheme.onSurface.withOpacity(0.6),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            widget.currentCouupon.createdBy,
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),

                    // Status & Action Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isActive ? 'ACTIVE' : 'INACTIVE',
                          style: TextStyle(
                            color: isActive ? Colors.green : Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: isActive
                                ? Colors.red.withOpacity(1)
                                : Colors.green.withOpacity(1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          onPressed: () => _showConfirmationDialog(
                            title: isActive
                                ? 'Deactivate Coupon'
                                : 'Activate Coupon',
                            message: isActive
                                ? 'Are you sure you want to deactivate this coupon?'
                                : 'Are you sure you want to activate this coupon?',
                            actionText: isActive ? 'Deactivate' : 'Activate',
                            onConfirm: () =>
                                _couponService.updateActivationCoupon(
                              widget.currentCouupon.docId!.id,
                              !widget.currentCouupon.isDeactivate,
                            ),
                          ),
                          child: Text(
                            isActive ? 'Deactivate' : 'Activate',
                            style: TextStyle(
                                color: isActive ? Colors.white : Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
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
      ),
    );
  }
}
