// ignore_for_file: library_private_types_in_public_api

import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:turf/screens/owner/analysis_module/controllers/coupon_owner_handler.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

class AddUpdateOwnerTurfCouponScreen extends StatefulWidget {
  final Coupon? coupon;
  final DocumentSnapshot docId;

  const AddUpdateOwnerTurfCouponScreen(
      {super.key, this.coupon, required this.docId});

  @override
  _AddUpdateOwnerTurfCouponScreenState createState() =>
      _AddUpdateOwnerTurfCouponScreenState();
}

class _AddUpdateOwnerTurfCouponScreenState
    extends State<AddUpdateOwnerTurfCouponScreen> {
  // Global key to uniquely identify the Form widget.
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _couponCodeController;
  late TextEditingController _couponNameController;
  late TextEditingController _discountController;
  bool _isCompany = false;
  bool _isDeactivate = false;
  final currentUser = FirebaseAuth.instance.currentUser!;
  final CouponService _couponService = CouponService();
  String selectType = "Select Type";

  @override
  void initState() {
    super.initState();
    _couponCodeController =
        TextEditingController(text: widget.coupon?.couponCode ?? '');
    _couponNameController =
        TextEditingController(text: widget.coupon?.couponName ?? '');
    _discountController =
        TextEditingController(text: widget.coupon?.discount.toString() ?? '');
    _isCompany = widget.coupon?.isCompany ?? false;
    _isDeactivate = widget.coupon?.isDeactivate ?? false;
    selectType = widget.coupon?.type ?? "Select Type";
  }

  @override
  void dispose() {
    _couponCodeController.dispose();
    _couponNameController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  void _addCoupon() {
    OwnerCouponHandlerController couponHandlerController =
        Get.find<OwnerCouponHandlerController>();

    // 1. Manually validate the DropdownButton first.
    if (selectType == "Select Type") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a coupon type.'),
          backgroundColor: Colors.red,
        ),
      );
      return; // Stop execution if the type is not selected
    }

    // 2. Trigger form validation. If it returns false, stop.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // 3. Proceed if all fields are valid.
    if (widget.coupon == null) {
      Coupon newCoupon = Coupon(
        docId: null,
        couponCode: _couponCodeController.text.trim(),
        couponName: _couponNameController.text.trim(),
        discount: double.tryParse(_discountController.text.trim()) ?? 0.0,
        type: selectType,
        isCompany: _isCompany,
        createdBy: currentUser.email!,
        createdUnderTurfId: widget.docId.id,
        isDeactivate: _isDeactivate,
      );
      _couponService.addCoupon(newCoupon);
    } else {
      Coupon coupon = Coupon(
        docId: widget.coupon!.docId,
        couponCode: _couponCodeController.text.trim(),
        couponName: _couponNameController.text.trim(),
        discount: double.tryParse(_discountController.text.trim()) ?? 0.0,
        type: selectType,
        isCompany: _isCompany,
        createdBy: widget.coupon!.createdBy,
        createdUnderTurfId: widget.coupon!.createdUnderTurfId,
        isDeactivate: _isDeactivate,
      );
      _couponService.updateCoupon(coupon.docId!.id, coupon);
    }

    couponHandlerController.fetchCouponsByTurfId(widget.docId.id);
    Navigator.pop(context);
  }

  void generateCouponCode() {
    const Uuid uuid = Uuid();
    String code = uuid.v4().substring(0, 8).toUpperCase();
    setState(() {
      _couponCodeController.text = code;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ConnectivityResult>(
      stream: NetworkHelper.connectivityStream.map(
          (list) => list.isNotEmpty ? list.first : ConnectivityResult.none),
      builder: (context, connectivitySnapshot) {
        final isOnline = connectivitySnapshot.data != ConnectivityResult.none;

        if (!isOnline) {
          return _buildOfflineUI();
        }

        return _buildPageScreenUI(context);
      },
    );
  }

  Widget _buildOfflineUI() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NoWifiIcon(
                size: 150,
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 20),
            Text(
              'No Internet Connection',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.tertiary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                foregroundColor: Theme.of(context).colorScheme.onTertiary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () async {
                final result = await Connectivity().checkConnectivity();
                if (result != ConnectivityResult.none) {
                  setState(() {});
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    final inputTextStyle = CustomTextStyle.bodyLarge(context).copyWith(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.bold);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButton(
          color: Colors.white,
        ),
        title: Text(
          widget.coupon == null ? 'Create new coupon' : 'Update Coupon',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      persistentFooterButtons: [
        SizedBox(
          width: double.infinity,
          child: GradientButton(
            onPressed: _addCoupon,
            widget: Text(
              widget.coupon == null ? 'Add' : 'Update',
              style: CustomTextStyle.titleMedium(context)
                  .copyWith(color: Colors.white),
            ),
          ),
        )
      ],
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        // Wrap the content in a Form widget and assign the key.
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _couponCodeController,
                        style: inputTextStyle,
                        decoration: const InputDecoration(
                          labelText: 'Coupon Code',
                        ),
                        // Added safer validation logic.
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a coupon code';
                          }
                          return null;
                        },
                      ),
                    ),
                    IconButton(
                      onPressed: generateCouponCode,
                      icon: const Icon(Icons.generating_tokens),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _couponNameController,
                  style: inputTextStyle,
                  decoration: InputDecoration(
                      labelText: 'Coupon Name', labelStyle: inputTextStyle),
                  // Added safer validation logic.
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a coupon name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _discountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: 'Discount', labelStyle: inputTextStyle),
                  style: inputTextStyle,
                  // Added a proper validator for the discount field.
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a discount amount';
                    }
                    final number = double.tryParse(value);
                    if (number == null) {
                      return 'Please enter a valid number';
                    }
                    if (number <= 0) {
                      return 'Discount must be greater than 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButton<String>(
                  value: selectType,
                  onChanged: (String? newValue) {
                    setState(() {
                      selectType = newValue!;
                    });
                  },
                  items: <String>['Select Type', 'Flat', 'Discount']
                      .map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        value,
                        style: CustomTextStyle.labelLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface),
                      ),
                    );
                  }).toList(),
                ),
                if (widget.coupon != null)
                  SwitchListTile(
                    title: Text(
                      'Is Deactivated',
                      style: CustomTextStyle.labelLarge(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface),
                    ),
                    value: _isDeactivate,
                    onChanged: (value) {
                      setState(() {
                        _isDeactivate = value;
                      });
                    },
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
