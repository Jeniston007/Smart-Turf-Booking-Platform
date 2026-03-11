import 'package:turf/screens/admin/2turf_management/tabs/turf_coupon_management/card.dart';
import 'package:turf/theme/app_color.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:turf/screens/admin/2turf_management/tabs/turf_coupon_management/tcoupon_add_screen.dart';

class TurfCouponListScreen extends StatefulWidget {
  final DocumentSnapshot docId;
  const TurfCouponListScreen({super.key, required this.docId});

  @override
  State<TurfCouponListScreen> createState() => _TurfCouponListScreenState();
}

class _TurfCouponListScreenState extends State<TurfCouponListScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final bool _isDesktop =
      false; // You can make this dynamic based on screen size

  void _deleteCoupon(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Delete Coupon',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        content: const Text('Are you sure you want to delete this coupon?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _firestore.collection('Coupons').doc(docId).delete();
              Navigator.pop(context);
            },
            child: Text(
              'Delete',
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

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: BackButton(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        title: const Text(
          'Turf Coupons',
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.add,
              color: Theme.of(context).colorScheme.surface,
            ),
            onPressed: () {
              Get.to(() => AddUpdateTurfCouponScreen(docId: widget.docId));
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('Coupons')
            .where('is_company', isEqualTo: false)
            .where('created_under_turf_id', isEqualTo: widget.docId.id)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                color: colorScheme.primary,
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.local_offer_outlined,
                    size: 48,
                    color: colorScheme.onSurface.withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No Coupons Available',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Get.to(
                          () => AddUpdateTurfCouponScreen(docId: widget.docId));
                    },
                    child: const Text('Create New Coupon'),
                  ),
                ],
              ),
            );
          }

          return _isDesktop
              ? _buildDesktopView(snapshot.data!.docs)
              : _buildMobileView(snapshot.data!.docs);
        },
      ),
    );
  }

  Widget _buildMobileView(List<QueryDocumentSnapshot> docs) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final doc = docs[index];
        final coupon = Coupon.fromFirestore(doc);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: CouponTemplate(
            currentCouupon: coupon,
            isDesktop: false,
            onDelete: () => _deleteCoupon(context, doc.id),
          ),
        );
      },
    );
  }

  Widget _buildDesktopView(List<QueryDocumentSnapshot> docs) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 400,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 3,
        ),
        itemCount: docs.length,
        itemBuilder: (context, index) {
          final doc = docs[index];
          final coupon = Coupon.fromFirestore(doc);
          return CouponTemplate(
            currentCouupon: coupon,
            isDesktop: true,
            onDelete: () => _deleteCoupon(context, doc.id),
          );
        },
      ),
    );
  }
}
