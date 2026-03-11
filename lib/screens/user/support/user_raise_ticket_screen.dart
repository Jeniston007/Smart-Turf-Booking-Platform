import 'package:turf/firebase/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:ui';

import '../../../widgets/back_button.dart';

class UserRaiseTicketScreen extends StatefulWidget {
  const UserRaiseTicketScreen({super.key});

  @override
  State<UserRaiseTicketScreen> createState() => _UserRaiseTicketScreenState();
}

class _UserRaiseTicketScreenState extends State<UserRaiseTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String _issueType = 'Payment';
  String _priority = 'Low';
  final TicketDataReferance _firebaseService = TicketDataReferance();
  bool _isLoading = false;

  /// Glassmorphic input decoration matching FAQ style
  InputDecoration _buildGlassInputDecoration(
      BuildContext context, String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: Color(0xFFB0B0B0),
        fontWeight: FontWeight.w500,
        fontSize: 14.0,
        fontFamily: 'Poppins',
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.0),
        borderSide: BorderSide(
          color: Colors.white.withOpacity(0.12),
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.0),
        borderSide: BorderSide(
          color: Colors.white.withOpacity(0.25),
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.0),
        borderSide: BorderSide(
          color: Colors.red.withOpacity(0.5),
          width: 1.0,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.0),
        borderSide: BorderSide(
          color: Colors.red.withOpacity(0.8),
          width: 1.5,
        ),
      ),
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
      errorStyle: const TextStyle(
        color: Colors.redAccent,
        fontSize: 12.0,
      ),
    );
  }

  /// Glass container widget matching FAQ style
  Widget _buildGlassContainer({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            border: Border.all(
              color: Colors.white.withOpacity(0.12),
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(16.0),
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
          child: child,
        ),
      ),
    );
  }

  /// Dropdown glass container
  Widget _buildDropdownGlassContainer({
    required String value,
    required List<String> items,
    required Function(String) onChanged,
    required String label,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: Colors.white.withOpacity(0.12),
              width: 1.0,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            dropdownColor: Colors.black.withOpacity(0.9),
            icon: const Icon(Icons.expand_more, color: Colors.white),
            items: items.map((item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 13.0),
                  child: Text(
                    item,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              );
            }).toList(),
            onChanged: (newValue) {
              if (newValue != null) {
                onChanged(newValue);
              }
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 1, 1, 1),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 1, 1, 1),
        leading: Center(
          child: Container(
            margin: const EdgeInsets.only(left: 12.0),
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(
              color: const Color(0xFF972DDB),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: const BackButtonWidget(
              color: Colors.white,
            ),
          ),
        ),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Raise a Ticket',
          style: TextStyle(
            color: Colors.white,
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
            color: const Color.fromARGB(255, 1, 1, 1),
          ),
          // Gradient overlays
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF972DDB).withOpacity(0.35),
                    const Color(0xFF972DDB).withOpacity(0.0),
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
                  colors: [
                    const Color(0xFF972DDB).withOpacity(0.25),
                    const Color(0xFF972DDB).withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          // Main content
          SingleChildScrollView(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
              child: _buildGlassContainer(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Email Field
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Email',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.0,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            TextFormField(
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w400,
                                fontSize: 14.0,
                                fontFamily: 'Poppins',
                              ),
                              cursorColor: const Color(0xFF972DDB),
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                hintText: "turf@gmail.com",
                                hintStyle: const TextStyle(
                                  color: Color(0xFF808080),
                                  fontSize: 14.0,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.0),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.12),
                                    width: 1.0,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.0),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.25),
                                    width: 1.5,
                                  ),
                                ),
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.05),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18.0,
                                  vertical: 14.0,
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Please enter an email";
                                }
                                if (!RegExp(
                                        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                                    .hasMatch(value)) {
                                  return "Please enter a valid email";
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Subject Field
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Subject',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.0,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            TextFormField(
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w400,
                                fontSize: 14.0,
                                fontFamily: 'Poppins',
                              ),
                              cursorColor: const Color(0xFF972DDB),
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              controller: _subjectController,
                              decoration: InputDecoration(
                                hintText: "Brief your issue",
                                hintStyle: const TextStyle(
                                  color: Color(0xFF808080),
                                  fontSize: 14.0,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.0),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.12),
                                    width: 1.0,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.0),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.25),
                                    width: 1.5,
                                  ),
                                ),
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.05),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18.0,
                                  vertical: 14.0,
                                ),
                              ),
                              validator: (value) =>
                                  value == null || value.isEmpty
                                      ? "Please enter a subject"
                                      : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Issue Type and Priority Row
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Issue Type',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.0,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  const SizedBox(height: 8.0),
                                  _buildDropdownGlassContainer(
                                    value: _issueType,
                                    items: [
                                      'Payment',
                                      'Technical',
                                      'Account',
                                      'Other'
                                    ],
                                    onChanged: (value) {
                                      setState(() {
                                        _issueType = value;
                                      });
                                    },
                                    label: 'Issue Type',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Priority',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.0,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  const SizedBox(height: 8.0),
                                  _buildDropdownGlassContainer(
                                    value: _priority,
                                    items: ['Low', 'Medium', 'High'],
                                    onChanged: (value) {
                                      setState(() {
                                        _priority = value;
                                      });
                                    },
                                    label: 'Priority',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Description Field
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Description',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.0,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            TextFormField(
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w400,
                                fontSize: 14.0,
                                fontFamily: 'Poppins',
                              ),
                              cursorColor: const Color(0xFF972DDB),
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              controller: _descriptionController,
                              maxLines: 5,
                              decoration: InputDecoration(
                                hintText: "Describe your issue.....",
                                hintStyle: const TextStyle(
                                  color: Color(0xFF808080),
                                  fontSize: 14.0,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.0),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.12),
                                    width: 1.0,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.0),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.25),
                                    width: 1.5,
                                  ),
                                ),
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.05),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18.0,
                                  vertical: 14.0,
                                ),
                              ),
                              validator: (value) =>
                                  value == null || value.isEmpty
                                      ? "Please describe your issue"
                                      : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        // File attachment info
                        const SizedBox(height: 32),
                        // Submit Button
                        ElevatedButton(
                          onPressed: _isLoading
                              ? null
                              : () async {
                                  if (_formKey.currentState?.validate() ??
                                      false) {
                                    setState(() {
                                      _isLoading = true;
                                    });
                                    await _firebaseService
                                        .createTicket(
                                      subject: _subjectController.text,
                                      body: _descriptionController.text,
                                      priority: _priority,
                                      type: _issueType,
                                    )
                                        .whenComplete(() {
                                      if (mounted) {
                                        setState(() {
                                          _isLoading = false;
                                        });
                                      }
                                      Get.back();
                                      Get.snackbar(
                                        'Success!',
                                        'Your ticket was created successfully.',
                                        snackPosition: SnackPosition.BOTTOM,
                                        backgroundColor: Colors.green.shade600,
                                        colorText: Colors.white,
                                      );
                                    });
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF972DDB),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  "Submit",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16.0,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                        ),
                      ],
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

  @override
  void dispose() {
    _subjectController.dispose();
    _emailController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}
