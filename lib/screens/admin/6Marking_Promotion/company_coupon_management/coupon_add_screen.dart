// ignore_for_file: library_private_types_in_public_api

import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/6Marking_Promotion/company_coupon_management/coupon_applied_successful_screen.dart';
import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

class AddUpdateCouponScreen extends StatefulWidget {
  final Coupon? coupon;

  const AddUpdateCouponScreen({super.key, this.coupon});

  @override
  _AddUpdateCouponScreenState createState() => _AddUpdateCouponScreenState();
}

class _AddUpdateCouponScreenState extends State<AddUpdateCouponScreen> {
  late TextEditingController _couponCodeController;
  late TextEditingController _couponNameController;
  late TextEditingController _discountController;
  bool _isCompany = true;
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
    _isCompany = widget.coupon?.isCompany ?? true;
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

  void route() {
    Navigator.pop(context);
    Get.to(() => CouponAppliedSuccessfulScreen(
          isCoupon: widget.coupon == null,
          couponCode: _couponCodeController.text,
        ));
  }

  void _addCoupon() {
    if (widget.coupon == null) {
      Coupon newCoupon = Coupon(
        docId: null,
        couponCode: _couponCodeController.text,
        couponName: _couponNameController.text,
        type: selectType,
        discount: double.tryParse(_discountController.text) ?? 0.0,
        isCompany: _isCompany,
        createdBy: currentUser.email!, // Update with actual user
        createdUnderTurfId: '', // Update with actual turf ID
        isDeactivate: _isDeactivate,
      );
      _couponService.addCoupon(newCoupon).whenComplete(() {
        route();
      });
    } else {
      Coupon coupon = Coupon(
        docId: widget.coupon!.docId,
        couponCode: _couponCodeController.text,
        couponName: _couponNameController.text,
        type: selectType,
        discount: double.tryParse(_discountController.text) ?? 0.0,
        isCompany: _isCompany,
        createdBy: widget.coupon!.createdBy,
        createdUnderTurfId: widget.coupon!.createdUnderTurfId,
        isDeactivate: _isDeactivate,
      );
      _couponService.updateCoupon(coupon.docId!.id, coupon).whenComplete(() {
        route();
      });
    }
    // Navigator.pop(context);
  }

  generateCouponCode() {
    const Uuid uuid = Uuid();
    String code = uuid
        .v4()
        .substring(0, 8)
        .toUpperCase(); // Generates an 8-character code
    setState(() {
      _couponCodeController.text = code;
    });
  }

  @override
  Widget build(BuildContext context) {
    final inputTextStyle = CustomTextStyle.bodyMedium(context).copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    );
    return Scaffold(
      persistentFooterAlignment: AlignmentDirectional.center,
      persistentFooterButtons: [
        SizedBox(
          width: double.infinity,
          child: GradientButton(
            onPressed: _addCoupon,
            widget:
                Text(widget.coupon == null ? 'Create Coupon' : 'Update Coupon'),
          ),
        )
      ],
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButtonWidget(
          color: Colors.white,
        ),
        title: Text(
          widget.coupon == null ? 'Add Coupon' : 'Update Coupon',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            spacing: 12,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: MediaQuery.sizeOf(context).width - 100,
                    height: 50,
                    child: TextFormField(
                      style: inputTextStyle,
                      controller: _couponCodeController,
                      decoration: InputDecoration(
                        labelText: 'Coupon Code',
                        labelStyle: CustomTextStyle.bodyMedium(context)
                            .copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSecondaryContainer,
                                fontWeight: FontWeight.bold),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                      onPressed: () {
                        generateCouponCode();
                      },
                      icon: const Icon(Icons.generating_tokens))
                ],
              ),
              TextFormField(
                style: inputTextStyle,
                controller: _couponNameController,
                decoration: InputDecoration(
                  labelText: 'Coupon Name',
                  labelStyle: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.bold),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ),
              ),
              TextFormField(
                controller: _discountController,
                style: inputTextStyle,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Discount',
                  labelStyle: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.bold),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ),
                onChanged: (value) {
                  if (value.isNotEmpty &&
                      !RegExp(r'^\d*\.?\d*$').hasMatch(value)) {
                    _discountController.text =
                        value.replaceAll(RegExp(r'[^\d.]'), '');
                    _discountController.selection = TextSelection.fromPosition(
                      TextPosition(offset: _discountController.text.length),
                    );
                  }
                },
              ),
              DropdownButton<String>(
                value: selectType, // Define this variable in your state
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
                      style: CustomTextStyle.bodyLarge(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface),
                    ),
                  );
                }).toList(),
              ),
              widget.coupon != null
                  ? SwitchListTile(
                      title: const Text('Is Deactivated'),
                      value: _isDeactivate,
                      onChanged: (value) {
                        setState(() {
                          _isDeactivate = value;
                        });
                      },
                    )
                  : const SizedBox(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
