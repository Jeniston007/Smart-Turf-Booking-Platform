// ignore_for_file: library_private_types_in_public_api

import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class AddUpdateTurfCouponScreen extends StatefulWidget {
  final Coupon? coupon;
  final DocumentSnapshot docId;

  const AddUpdateTurfCouponScreen(
      {super.key, this.coupon, required this.docId});

  @override
  _AddUpdateTurfCouponScreenState createState() =>
      _AddUpdateTurfCouponScreenState();
}

class _AddUpdateTurfCouponScreenState extends State<AddUpdateTurfCouponScreen> {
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
    if (widget.coupon == null) {
      Coupon newCoupon = Coupon(
        docId: null,
        couponCode: _couponCodeController.text,
        couponName: _couponNameController.text,
        discount: double.tryParse(_discountController.text) ?? 0.0,
        type: selectType,
        isCompany: _isCompany,
        createdBy: currentUser.email!, // Update with actual user
        createdUnderTurfId: widget.docId.id, // Update with actual turf ID
        isDeactivate: _isDeactivate,
      );
      _couponService.addCoupon(newCoupon);
    } else {
      Coupon coupon = Coupon(
        docId: widget.coupon!.docId,
        couponCode: _couponCodeController.text,
        couponName: _couponNameController.text,
        discount: double.tryParse(_discountController.text) ?? 0.0,
        type: selectType,
        isCompany: _isCompany,
        createdBy: widget.coupon!.createdBy, // Update with actual user
        createdUnderTurfId:
            widget.coupon!.createdUnderTurfId, // Update with actual turf ID
        isDeactivate: _isDeactivate,
      );
      _couponService.updateCoupon(coupon.docId!.id, coupon);
    }
    Navigator.pop(context);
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
    final inputTextStyle = CustomTextStyle.bodyLarge(context)
        .copyWith(color: Theme.of(context).colorScheme.onSurface);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButton(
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
                      controller: _couponCodeController,
                      style: inputTextStyle,
                      decoration: const InputDecoration(
                        labelText: 'Coupon Code',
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
                controller: _couponNameController,
                style: inputTextStyle,
                decoration: InputDecoration(
                    labelText: 'Coupon Name', labelStyle: inputTextStyle),
              ),
              TextFormField(
                controller: _discountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: 'Discount', labelStyle: inputTextStyle),
                style: inputTextStyle,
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
              widget.coupon != null
                  ? SwitchListTile(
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
                    )
                  : const SizedBox(),
              const SizedBox(height: 20),
              GradientButton(
                onPressed: _addCoupon,
                widget: Text(
                  widget.coupon == null ? 'Add' : 'Update',
                  style: CustomTextStyle.labelLarge(context)
                      .copyWith(color: Theme.of(context).colorScheme.onSurface),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
