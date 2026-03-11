import 'dart:io';
import 'dart:ui';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class BannerImagesScreen extends StatefulWidget {
  const BannerImagesScreen({super.key});

  @override
  State<BannerImagesScreen> createState() => _BannerImagesScreenState();
}

class _BannerImagesScreenState extends State<BannerImagesScreen> {
  final List<String> bannerImages = [];
  bool _isLoading = true;
  String? _error;

  Future<void> _fetchBannerImages() async {
    try {
      final bannerImagesRef = await FirebaseFirestore.instance
          .collection('Company')
          .doc('banner')
          .get();
      final images = bannerImagesRef.data();
      if (images != null && images['images'] != null) {
        bannerImages
          ..clear()
          ..addAll(List<String>.from(images['images']));
      } else {
        _error = 'No images found';
      }
    } catch (e) {
      _error = 'Failed to load images';
    }
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> addBannerImages(List<String> newImageUrls) async {
    final docRef =
        FirebaseFirestore.instance.collection('Company').doc('banner');
    try {
      final doc = await docRef.get();
      List<dynamic> currentImages = [];
      if (doc.exists && doc.data()?['images'] != null) {
        currentImages = List.from(doc.data()!['images']);
      }
      for (var url in newImageUrls) {
        if (!currentImages.contains(url)) {
          currentImages.add(url);
        }
      }
      await docRef.set({'images': currentImages}, SetOptions(merge: true));
      Get.snackbar('Success', 'Banner images updated!',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.green);
      await _fetchBannerImages();
    } catch (e) {
      Get.snackbar('Error', 'Failed to add images: $e',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
    }
  }

  Future<void> _deleteBannerImage(String imageUrl) async {
    final docRef =
        FirebaseFirestore.instance.collection('Company').doc('banner');
    try {
      final doc = await docRef.get();
      if (doc.exists && doc.data()?['images'] != null) {
        List<dynamic> currentImages = List.from(doc.data()!['images']);
        currentImages.remove(imageUrl);
        await docRef.update({'images': currentImages});
        Get.snackbar('Deleted', 'Banner image deleted!',
            snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
        await _fetchBannerImages();
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete image: $e',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchBannerImages();
  }

  Widget buildInfo() {
    return Scaffold(
      appBar: AppBar(
        leading: BackButtonWidget(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        title: const Text('Banner Info'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 16),
            Row(
              spacing: 8,
              children: [
                const Icon(
                  Icons.circle,
                  size: 8,
                ),
                Text(
                  'Tap the delete button on the top right corner of each banner to remove it.',
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButtonWidget(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        title: Text(
          'Banner Images',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(FluentIcons.info_20_filled),
            onPressed: () {
              setState(() {
                Get.to(buildInfo());
              });
            },
          ),
          IconButton(
            icon: Icon(FluentIcons.add_circle_20_filled),
            onPressed: () {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) {
                  return _BannerImagePickerDialog(
                    onImagesSelected: (List<XFile> files) async {
                      if (files.isNotEmpty) {
                        List<String> uploadedUrls = [];
                        for (var image in files) {
                          File file = File(image.path);
                          String fileName =
                              'banner_images/${DateTime.now().millisecondsSinceEpoch}_${image.name}';
                          Reference storageRef =
                              FirebaseStorage.instance.ref().child(fileName);
                          UploadTask uploadTask = storageRef.putFile(file);
                          TaskSnapshot snapshot = await uploadTask;
                          String downloadUrl =
                              await snapshot.ref.getDownloadURL();
                          uploadedUrls.add(downloadUrl);
                        }
                        await addBannerImages(uploadedUrls);
                      }
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : bannerImages.isEmpty
                  ? Center(
                      child: Text(
                      'No banner images found.',
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ))
                  : ListView.builder(
                      padding: const EdgeInsets.all(8.0),
                      itemCount: bannerImages.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child:
                              _buildBannerImageContainer(bannerImages[index]),
                        );
                      },
                    ),
    );
  }

  Widget _buildBannerImageContainer(String bannerImage) {
    Future<void> _showDeleteDialog() async {
      final result = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Delete Banner Image',
              style: CustomTextStyle.bodyLarge(context).copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              )),
          content: Text(
            'Are you sure you want to delete this banner image?',
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop('cancel'),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop('delete'),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );
      if (result == 'delete') {
        await _deleteBannerImage(bannerImage);
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        children: [
          SizedBox(
            height: 200,
            width: double.infinity,
            child: Image.network(
              bannerImage,
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.15),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Align(
              alignment: Alignment.center,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Container(
                  height: 190,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    image: DecorationImage(
                      image: NetworkImage(bannerImage),
                      fit: BoxFit.fill,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.10),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // DELETE BUTTON - Positioned at top right corner
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: Icon(
                  FluentIcons.delete_20_filled,
                  color: Colors.white,
                  size: 20,
                ),
                onPressed: _showDeleteDialog,
                tooltip: 'Delete Banner',
                padding: EdgeInsets.all(4),
                constraints: BoxConstraints(
                  minWidth: 36,
                  minHeight: 36,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerImagePickerDialog extends StatefulWidget {
  final Function(List<XFile>) onImagesSelected;
  const _BannerImagePickerDialog({required this.onImagesSelected});

  @override
  State<_BannerImagePickerDialog> createState() =>
      _BannerImagePickerDialogState();
}

class _BannerImagePickerDialogState extends State<_BannerImagePickerDialog> {
  final List<XFile> _selectedImages = [];
  bool _isUploading = false;

  Future<void> _pickImages() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile>? images = await picker.pickMultiImage();
    if (images != null && images.isNotEmpty) {
      setState(() {
        for (var img in images) {
          if (!_selectedImages.any((x) => x.path == img.path)) {
            _selectedImages.add(img);
          }
        }
      });
    }
  }

  void _removeSelectedImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    // ignore: deprecated_member_use
    return WillPopScope(
      onWillPop: () async => !_isUploading,
      child: AlertDialog(
        title: Text(
          'Add Banner Images',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 12.0), // Adjust these values
                  minimumSize: Size
                      .zero, // Allows the button to be smaller than the default minimum
                  tapTargetSize: MaterialTapTargetSize
                      .shrinkWrap, // Ensures the tap target is only as big as the visual size
                ),
                icon: const Icon(Icons.photo_library,
                    color: Colors.white), // Ensure icon color contrasts
                label: const Text(
                  'Select Images',
                  style: TextStyle(
                      color: Colors.white), // Ensure text color contrasts
                ),
                onPressed: _pickImages,
              ),
              const SizedBox(height: 24),
              _selectedImages.isEmpty
                  ? Center(
                      child: Text(
                      'No images selected.',
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ))
                  : SizedBox(
                      height: 90,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _selectedImages.length,
                        itemBuilder: (context, index) {
                          return Stack(children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(_selectedImages[index].path),
                                  width: 60,
                                  height: 75,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              top: -2,
                              right: -2,
                              child: InkWell(
                                onTap: () => _removeSelectedImage(index),
                                child: const Icon(
                                  Icons.cancel,
                                  size: 18,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ]);
                        },
                      ),
                    ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isUploading ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _selectedImages.isEmpty || _isUploading
                ? null
                : () async {
                    setState(() => _isUploading = true);
                    await widget.onImagesSelected(_selectedImages);
                    setState(() => _isUploading = false);
                    Navigator.of(context).pop();
                  },
            child: _isUploading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Upload'),
          ),
        ],
      ),
    );
  }
}
