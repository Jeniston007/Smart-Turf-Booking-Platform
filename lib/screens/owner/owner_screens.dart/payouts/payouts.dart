import 'dart:convert';
import 'dart:math';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/owner/owner_screens.dart/payouts/payout_screen_new.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;

class Payouts extends StatefulWidget {
  final String turfId;
  const Payouts({super.key, required this.turfId});

  @override
  State<Payouts> createState() => _PayoutsState();
}

class _PayoutsState extends State<Payouts> {
  final _formKey = GlobalKey<FormState>();
  final _accountNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _pinController = TextEditingController();
  final _accountEmailController = TextEditingController();
  final _accountPhoneController = TextEditingController();

  bool isLoading = true;
  bool isSubmitting = false;
  bool showForm = false;
  bool isEditing = false;
  bool isRefreshing = false;
  late DocumentSnapshot userDoc;
  String? existingBeneId;

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    setState(() => isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      try {
        // Query for documents where 'email' field matches user's email
        final querySnapshot = await FirebaseFirestore.instance
            .collection('Users')
            .where('email', isEqualTo: user.email)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          final doc = querySnapshot.docs.first;
          final data = doc.data();

          // Set existingBeneId FIRST before populating controllers
          setState(() {
            userDoc = doc;
            existingBeneId = data['beneficiary_id']?.toString();
          });

          // Populate controllers with existing data
          _accountNameController.text = data['beneficiary_name'] ?? '';
          _accountNumberController.text = data['bank_account_number'] ?? '';
          _ifscController.text = data['bank_ifsc'] ?? '';
          _addressController.text = data['beneficiary_address'] ?? '';
          _cityController.text = data['beneficiary_city'] ?? '';
          _stateController.text = data['beneficiary_state'] ?? '';
          _pinController.text = data['beneficiary_postal_code'] ?? '';
          _accountEmailController.text =
              data['beneficiary_email'] ?? user.email ?? '';
          _accountPhoneController.text = data['beneficiary_phone'] ?? '';

          setState(() {
            isLoading = false;
            isRefreshing = false;
            showForm = (data['bank_account_number'] ?? '').toString().isEmpty;
          });
        } else {
          setState(() {
            isLoading = false;
            isRefreshing = false;
            showForm = true;
          });
        }
      } catch (e) {
        debugPrint("Error fetching user data: $e");
        setState(() {
          isLoading = false;
          isRefreshing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading data: ${e.toString()}")),
        );
      }
    } else {
      setState(() {
        isLoading = false;
        isRefreshing = false;
      });
    }
  }

  void enableEditMode() {
    setState(() {
      showForm = true;
      isEditing = true;
    });
  }

  void cancelEdit() {
    setState(() {
      showForm = false;
      isEditing = false;
    });
  }

  Future<void> updateUserData() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSubmitting = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User not authenticated")),
      );
      setState(() => isSubmitting = false);
      return;
    }

    try {
      // Use existing beneId if editing, otherwise generate new one
      final beneId = isEditing
          ? existingBeneId
          : 'BENE${Random().nextInt(999999).toString().padLeft(6, '0')}';

      // Validate that beneId is not null when editing
      if (isEditing && (beneId == null || beneId.isEmpty)) {
        throw Exception(
            'Beneficiary ID not found. Please add new bank details.');
      }

      // Validate email format
      final email = _accountEmailController.text.trim();
      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
        throw Exception('Please enter a valid email address');
      }

      // Validate phone number
      final phone = _accountPhoneController.text.trim();
      if (phone.length < 10) {
        throw Exception('Phone number must be at least 10 digits');
      }

      // Data for HTTP request
      final httpData = {
        'bene_id': beneId!,
        'account_name': _accountNameController.text.trim(),
        'account_number': _accountNumberController.text.trim(),
        'ifsc': _ifscController.text.trim(),
        'address': _addressController.text.trim(),
        'city': _cityController.text.trim(),
        'state': _stateController.text.trim(),
        'pin': _pinController.text.trim(),
        'acc_email': email,
        'acc_phone': phone,
      };

      // Call Cloud Function for adding beneficiary
      final response = await http.post(
        Uri.parse(
            'https://us-central1-turf.cloudfunctions.net/addCashfreeBeneficiary'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(httpData),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(responseData['message'] ??
            responseData['error'] ??
            'Failed to ${isEditing ? 'update' : 'add'} beneficiary (HTTP ${response.statusCode})');
      }

      if (responseData['status'] != 'SUCCESS') {
        throw Exception(responseData['message'] ??
            'Failed to ${isEditing ? 'update' : 'add'} beneficiary');
      }

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(responseData['message'] ??
              "Bank details ${isEditing ? 'updated' : 'saved'} successfully!"),
          backgroundColor: Colors.green,
        ),
      );

      // Force refresh the user data with loading state
      setState(() => isRefreshing = true);
      await fetchUserData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
      debugPrint("Update error: $e");
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Show loading overlay when refreshing after update
    if (isRefreshing) {
      return Stack(
        children: [
          _buildPayoutScreenWithEditOption(theme, colorScheme),
          Container(
            color: Colors.black54,
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LoadingProgressIndicator(),
                  SizedBox(height: 20),
                  Text(
                    "Please wait while we refresh your data",
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: isLoading
          ? const Center(
              child: LoadingProgressIndicator(),
            )
          : showForm
              ? _buildBankDetailsForm(theme, colorScheme)
              : _buildPayoutScreenWithEditOption(theme, colorScheme),
    );
  }

  Widget _buildBankDetailsForm(ThemeData theme, ColorScheme colorScheme) {
    return Stack(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: isEditing ? cancelEdit : null,
                        ),
                        Expanded(
                          child: Text(
                            isEditing
                                ? 'Edit Bank Details'
                                : 'Add Bank Details',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildTextField(
                      controller: _accountNameController,
                      label: 'Account Holder Name',
                      isRequired: true,
                      icon: Icons.person_outline,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _accountNumberController,
                      label: 'Account Number',
                      isRequired: true,
                      keyboardType: TextInputType.number,
                      icon: Icons.credit_card_outlined,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _ifscController,
                      label: 'IFSC Code',
                      isRequired: true,
                      icon: Icons.code_outlined,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _accountEmailController,
                      label: 'Account Email',
                      isRequired: true,
                      keyboardType: TextInputType.emailAddress,
                      icon: Icons.email_outlined,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _accountPhoneController,
                      label: 'Account Phone',
                      isRequired: true,
                      keyboardType: TextInputType.phone,
                      icon: Icons.phone_outlined,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _addressController,
                      label: 'Address',
                      icon: Icons.home_outlined,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _cityController,
                            label: 'City',
                            icon: Icons.location_city_outlined,
                            colorScheme: colorScheme,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            controller: _stateController,
                            label: 'State',
                            icon: Icons.map_outlined,
                            colorScheme: colorScheme,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _pinController,
                      label: 'PIN Code',
                      keyboardType: TextInputType.number,
                      icon: Icons.pin_outlined,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        if (isEditing) ...[
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colorScheme.onSurface,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: isSubmitting ? null : cancelEdit,
                              child: const Text('CANCEL'),
                            ),
                          ),
                          const SizedBox(width: 16),
                        ],
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isSubmitting
                                  ? Colors.grey
                                  : colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                            ),
                            onPressed: isSubmitting
                                ? null
                                : () {
                                    if (_formKey.currentState!.validate()) {
                                      updateUserData();
                                    }
                                  },
                            child: isSubmitting
                                ? const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white),
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Text(
                                        'PROCESSING...',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    isEditing
                                        ? 'UPDATE DETAILS'
                                        : 'SAVE DETAILS',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Loading overlay for form submission
        if (isSubmitting)
          Container(
            color: Colors.black54,
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LoadingProgressIndicator(),
                  SizedBox(height: 20),
                  Text(
                    "Please wait while we save your bank details",
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPayoutScreenWithEditOption(
      ThemeData theme, ColorScheme colorScheme) {
    return PayoutScreenNew(
      turfId: widget.turfId,
      onEditBeneficiary: enableEditMode,
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required ColorScheme colorScheme,
    bool isRequired = false,
    TextInputType? keyboardType,
    IconData? icon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      enabled: !isSubmitting, // Disable fields when submitting
      style: TextStyle(
        color: colorScheme.onSurface,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon) : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.5),
      ),
      validator: isRequired
          ? (value) {
              if (value!.isEmpty) return '$label is required';
              if (label.contains('Email') && !value.contains('@')) {
                return 'Please enter a valid email';
              }
              if (label.contains('Phone') && value.length < 10) {
                return 'Please enter a valid phone number';
              }
              if (label.contains('Account Number') && value.length < 9) {
                return 'Please enter a valid account number';
              }
              if (label.contains('IFSC') && value.length != 11) {
                return 'IFSC code must be 11 characters';
              }
              return null;
            }
          : null,
    );
  }

  @override
  void dispose() {
    _accountNameController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pinController.dispose();
    _accountEmailController.dispose();
    _accountPhoneController.dispose();
    super.dispose();
  }
}
