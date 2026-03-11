import 'dart:io';
import 'dart:ui';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';

class AddReviewScreen extends StatefulWidget {
  final String turfId;
  const AddReviewScreen({
    super.key,
    required this.turfId,
  });

  @override
  _AddReviewScreenState createState() => _AddReviewScreenState();
}

class _AddReviewScreenState extends State<AddReviewScreen> {
  double _rating = 0;
  final TextEditingController _reviewController = TextEditingController();
  final List<File> _selectedImages = [];
  bool _isSubmitting = false;
  bool _isLoadingTurf = true;
  Map<String, dynamic>? _turfData;
  int _reviewCharCount = 0;
  final UserDataReferance userDataReferance = UserDataReferance();
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  //  to control the blur effect
  bool _showBlur = false;

  @override
  void initState() {
    super.initState();
    _fetchTurfData();
    _reviewController.addListener(() {
      setState(() {
        _reviewCharCount = _reviewController.text.length;
      });
    });
  }

  void _showSuccessDialog() {
    // Trigger the blur effect
    setState(() {
      _showBlur = true;
    });

    Get.dialog(
      barrierDismissible: false, // User can't dismiss by tapping outside
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Lottie.asset(
              'assets/Success.json',
              width: MediaQuery.of(context).size.width * 0.6,
              height: MediaQuery.of(context).size.height * 0.3,
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 16),
            Text(
              "Review Submitted!",
              textAlign: TextAlign.center,
              style: CustomTextStyle.headlineSmall(context).copyWith(
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );

    // 2 seconds then navigate back
    Future.delayed(const Duration(seconds: 2), () {
      if (Get.isDialogOpen ?? false) {
        Get.back(); // Close the dialog
      }
      if (mounted) {
        Navigator.of(context).pop(); // Go back to the previous screen
      }
    });
  }

  Future<void> _fetchTurfData() async {
    try {
      final doc = await _firestore.collection('Turfs').doc(widget.turfId).get();
      if (doc.exists) {
        setState(() {
          _turfData = doc.data();
          _isLoadingTurf = false;
        });
      } else {
        setState(() {
          _isLoadingTurf = false;
        });
      }
    } catch (e) {
      print('Error fetching turf data: $e');
      setState(() {
        _isLoadingTurf = false;
      });
    }
  }

  Future<double> _calculateAverageRating() async {
    try {
      final reviewSnapshot = await _firestore
          .collection('Review')
          .where('turf_id', isEqualTo: widget.turfId)
          .get();

      if (reviewSnapshot.docs.isEmpty) {
        return 0.0;
      }

      double totalRating = 0.0;
      for (var doc in reviewSnapshot.docs) {
        totalRating += (doc.data()['rating_star'] ?? 0.0).toDouble();
      }

      return totalRating / reviewSnapshot.docs.length;
    } catch (e) {
      print('Error calculating average rating: $e');
      return 0.0;
    }
  }

  Future<void> _pickImages() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> pickedFiles = await picker.pickMultiImage();

    if (pickedFiles.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(pickedFiles.map((file) => File(file.path)));
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<List<String>> _uploadImages() async {
    List<String> imageUrls = [];
    for (File image in _selectedImages) {
      String fileName =
          "review_images/${DateTime.now().millisecondsSinceEpoch}.jpg";
      UploadTask uploadTask = _storage.ref().child(fileName).putFile(image);
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();
      imageUrls.add(downloadUrl);
    }
    return imageUrls;
  }

  Future<void> _submitReview() async {
    if (_rating == 0 || _reviewController.text.trim().isEmpty) {
      Get.snackbar("Error", "Please provide a rating and review.",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade300);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      String userId = await userDataReferance.getCurrentUserId() ?? "anonymous";
      List<String> imageUrls =
          _selectedImages.isNotEmpty ? await _uploadImages() : [];

      // Wait for the review to be added
      await _firestore.collection("Review").add({
        "rating_star": _rating,
        "reviews": _reviewController.text.trim(),
        "images": imageUrls,
        "user_id": userId,
        "turf_id": widget.turfId,
        "timestamp": FieldValue.serverTimestamp(),
      });

      // Call the success dialog which handles navigation
      _showSuccessDialog();
    } catch (e) {
      Get.snackbar("Error", "Error: $e",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade300);
      // If an error occurs, stop the submitting indicator
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildStarRating() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        return IconButton(
          icon: Icon(
            Icons.star,
            color: index < _rating ? Colors.amber : Colors.grey,
            size: 28,
          ),
          onPressed: () {
            setState(() {
              _rating = (index + 1).toDouble();
            });
          },
        );
      }),
    );
  }

  Widget _buildImagePreview() {
    return _selectedImages.isEmpty
        ? const SizedBox()
        : Wrap(
            spacing: 10,
            runSpacing: 10,
            children: List.generate(_selectedImages.length, (index) {
              return Stack(
                alignment: Alignment.topRight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      _selectedImages[index],
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _removeImage(index),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.close,
                          color: Theme.of(context).colorScheme.onSurface,
                          size: 18),
                    ),
                  ),
                ],
              );
            }),
          );
  }

  Widget _buildReviewInput() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      width: double.infinity,
      height: 189,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 16,
                  top: 16.50,
                  right: 16,
                  child: TextField(
                    controller: _reviewController,
                    maxLines: 5,
                    maxLength: 120,
                    style: const TextStyle(
                      color: Color(0xFFE8E8E8),
                      fontSize: 16,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Describe your review.....',
                      hintStyle: TextStyle(
                        color: Color(0xFFE8E8E8),
                        fontSize: 16,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w500,
                      ),
                      border: InputBorder.none,
                      counterText: '', // Hide default counter
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 16,
                  child: GestureDetector(
                    onTap: _pickImages,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFF972DDB),
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: const Icon(
                        Icons.attach_file,
                        size: 18,
                        color: Color(0xFFE8E8E8),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 54,
                  bottom: 22,
                  child: Text(
                    'Attach a file',
                    style: TextStyle(
                      color: Color(0xFFE8E8E8),
                      fontSize: 12,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 20,
                  child: Text(
                    '$_reviewCharCount/120',
                    style: const TextStyle(
                      color: Color(0xFFE8E8E8),
                      fontSize: 14,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTurfCard() {
    if (_isLoadingTurf) {
      return Container(
        height: 226,
        margin: const EdgeInsets.symmetric(horizontal: 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: const Center(
                  child: CircularProgressIndicator(color: Color(0xFF972DDB))),
            ),
          ),
        ),
      );
    }

    if (_turfData == null) {
      return const SizedBox();
    }

    final images = _turfData!['images'] as List<dynamic>?;
    final imageUrl = (images != null && images.isNotEmpty)
        ? images[0].toString()
        : "https://via.placeholder.com/364x234";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      height: 200,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFFEFEFE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: -8,
            child: Container(
              width: MediaQuery.of(context).size.width - 48,
              height: 208,
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: NetworkImage(imageUrl),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 113,
            child: Container(
              width: MediaQuery.of(context).size.width - 48,
              height: 87,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33171717), Color(0xFF030303)],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 130,
            child: Text(
              _turfData!['name'] ?? 'Turf Name',
              style: const TextStyle(
                color: Color(0xFFFEFEFE),
                fontSize: 16,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 158,
            child: SizedBox(
              width: MediaQuery.of(context).size.width - 80,
              child: Text(
                _turfData!['location'] ?? 'Location',
                style: const TextStyle(
                  color: Color(0xFFDADADA),
                  fontSize: 12,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 104,
            child: FutureBuilder<double>(
              future: _calculateAverageRating(),
              builder: (context, snapshot) {
                final rating = snapshot.data ?? 0.0;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF972DDB),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Color(0xFFFEFEFE),
                          fontSize: 12,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.star,
                          size: 12, color: Color(0xFFFEFEFE)),
                    ],
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: 20,
            top: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFEFEFE),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Bookable',
                style: TextStyle(
                  color: Color(0xFF191919),
                  fontSize: 12,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Positioned(
            right: 20,
            top: 20,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFFFEFEFE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.favorite_border,
                size: 16,
                color: Color(0xFF191919),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color.fromARGB(255, 1, 1, 1),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  width: 48,
                  height: 48,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF972DDB).withOpacity(0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Color(0xFFFDFDFD),
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
        ),
        centerTitle: true,
        title: const Text(
          'Add Review',
          style: TextStyle(
            color: Color(0xFFFDFDFD),
            fontSize: 24,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Stack(
        children: [
          Stack(
            children: [
              Container(
                color: const Color.fromARGB(255, 1, 1, 1),
              ),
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
              SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                        height: kToolbarHeight +
                            MediaQuery.of(context).padding.top +
                            20),
                    _buildTurfCard(),
                    const Padding(
                      padding: EdgeInsets.only(left: 24, top: 24),
                      child: Text(
                        'Your Review',
                        style: TextStyle(
                          color: Color(0xFFFDFDFD),
                          fontSize: 20,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildReviewInput(),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: _buildImagePreview(),
                    ),
                    const SizedBox(height: 32),
                    const Center(
                      child: Text(
                        'Rate your Experience!!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFFDFDFD),
                          fontSize: 20,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildStarRating(),
                    const SizedBox(height: 32),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF972DDB).withOpacity(0.8),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.2)),
                              ),
                              child: ElevatedButton(
                                onPressed: _isSubmitting ? null : _submitReview,
                                style: ElevatedButton.styleFrom(
                                  elevation: 0,
                                  backgroundColor: Colors.transparent,
                                  disabledBackgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: _isSubmitting
                                    ? const LoadingProgressIndicator()
                                    : const Text(
                                        'Submit Review',
                                        style: TextStyle(
                                          color: Color(0xFFFDFDFD),
                                          fontSize: 18,
                                          fontFamily: 'Poppins',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),

          // blur overlay
          if (_showBlur)
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
              child: Container(
                color: Colors.black.withOpacity(0.1),
              ),
            ),
        ],
      ),
    );
  }
}
