import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get/get.dart';

class ImageComponent extends StatefulWidget {
  final Function(List<String>) onImagesPicked;

  const ImageComponent({super.key, required this.onImagesPicked});
  @override
  State<ImageComponent> createState() => _ImageComponentState();
}

class _ImageComponentState extends State<ImageComponent> {
  final ImagePicker _imagePicker = ImagePicker();
  final List<File> _selectedImages = [];
  File? _mainImage;

  Future<void> _pickAndUploadImage() async {
    final List<XFile> images = await _imagePicker.pickMultiImage();

    if (images.isNotEmpty) {
      try {
        List<File> files = images.map((image) => File(image.path)).toList();
        List<String> uploadedImageUrls = [];

        for (File file in files) {
          String fileName =
              'images/${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';
          Reference storageRef = FirebaseStorage.instance.ref().child(fileName);
          UploadTask uploadTask = storageRef.putFile(file);
          TaskSnapshot snapshot = await uploadTask;
          String downloadUrl = await snapshot.ref.getDownloadURL();
          uploadedImageUrls.add(downloadUrl); // Collect the image URLs

          setState(() {
            _selectedImages.add(file);
            _mainImage = _selectedImages.first;
          });
        }

        widget.onImagesPicked(uploadedImageUrls);
      } catch (e) {
        debugPrint(e.toString());
        Get.snackbar('Error', 'Failed to upload images: $e',
            snackPosition: SnackPosition.BOTTOM);
      }
    } else {
      Get.snackbar('Error', 'No images selected',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  void delete(int index) {
    setState(() {
      _selectedImages.removeAt(index); // Remove the image at the given index
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _pickAndUploadImage,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Container(
            height: 300,
            width: 350,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: Colors.grey[500],
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: _mainImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: Image.file(
                            _mainImage!,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Center(
                          child: Text(
                            "Tap to add images",
                            style:
                                TextStyle(color: Colors.white.withOpacity(0.8)),
                          ),
                        ),
                ),
                if (_selectedImages.isNotEmpty)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      color: Colors.white.withOpacity(0.3),
                      height: 100,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _selectedImages.map((image) {
                            int index = _selectedImages.indexOf(image);
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _mainImage = _selectedImages[index];
                                });
                              },
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 5),
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(5.0),
                                  child: ClipRRect(
                                      borderRadius: BorderRadius.circular(5),
                                      child: Stack(
                                        children: [
                                          Image.file(
                                            image,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: double.infinity,
                                          ),
                                          Positioned(
                                            top: 0,
                                            right: 0,
                                            child: IconButton(
                                              icon: const Icon(
                                                Icons.delete,
                                                color: Colors.red,
                                              ),
                                              onPressed: () {
                                                delete(index);
                                              },
                                            ),
                                          ),
                                        ],
                                      )),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UpdateImageComponent extends StatefulWidget {
  final DocumentSnapshot? turfId;
  const UpdateImageComponent({super.key, required this.turfId});

  @override
  State<UpdateImageComponent> createState() => _UpdateImageComponentState();
}

class _UpdateImageComponentState extends State<UpdateImageComponent> {
  final ImagePicker _imagePicker = ImagePicker();
  final List<File> _selectedImages = []; // For new images
  final List<String> _networkImages = []; // For existing images
  final List<dynamic> _undoStack = []; // Undo stack to track actions

  File? _mainImage;
  bool _isUploading = false; // Track image upload status

  @override
  void initState() {
    super.initState();
    _loadNetworkImages();
  }

  // Load existing images from the document
  Future<void> _loadNetworkImages() async {
    if (widget.turfId != null && widget.turfId!.data() != null) {
      final data = widget.turfId!.data() as Map<String, dynamic>;
      if (data.containsKey('images')) {
        setState(() {
          _networkImages.addAll(List<String>.from(data['images']));
        });
      }
    }
  }

  // Function to pick and upload new images
  Future<void> _pickAndUploadImage() async {
    setState(() {
      _isUploading = true; // Start loading when picking images
    });

    final List<XFile> images = await _imagePicker.pickMultiImage();

    if (images.isNotEmpty) {
      try {
        List<File> files = images.map((image) => File(image.path)).toList();
        List<String> uploadedImageUrls = [];

        for (File file in files) {
          String fileName =
              'images/${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';
          Reference storageRef = FirebaseStorage.instance.ref().child(fileName);
          UploadTask uploadTask = storageRef.putFile(file);
          TaskSnapshot snapshot = await uploadTask;
          String downloadUrl = await snapshot.ref.getDownloadURL();
          uploadedImageUrls.add(downloadUrl);

          setState(() {
            _selectedImages.add(file); // Add to local file list
            _undoStack.add({'action': 'addLocal', 'file': file}); // Track undo
            _mainImage ??= _selectedImages.first;
          });
        }

        // Optionally update the document with new image URLs
        if (widget.turfId != null) {
          final List<String> updatedImages = [
            ..._networkImages,
            ...uploadedImageUrls
          ];
          await widget.turfId!.reference.update({'images': updatedImages});
          setState(() {
            _networkImages.addAll(uploadedImageUrls);
            for (var url in uploadedImageUrls) {
              _undoStack
                  .add({'action': 'addNetwork', 'url': url}); // Track undo
            }
          });
        }
      } catch (e) {
        debugPrint(e.toString());
        Get.snackbar('Error', 'Failed to upload images: $e',
            snackPosition: SnackPosition.BOTTOM);
      }
    } else {
      Get.snackbar('Error', 'No images selected',
          snackPosition: SnackPosition.BOTTOM);
    }

    setState(() {
      _isUploading = false; // End loading when upload completes
    });
  }

  void deleteNetworkImage(int index) {
    setState(() {
      String removedImage = _networkImages.removeAt(index);
      _undoStack
          .add({'action': 'deleteNetwork', 'url': removedImage}); // Track undo
    });
    if (widget.turfId != null) {
      widget.turfId!.reference.update({'images': _networkImages});
    }
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    if (_isUploading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Stack(
        children: [
          Row(
            children: [
              // Display network images
              Wrap(
                spacing: 8.0,
                children: _networkImages
                    .asMap()
                    .entries
                    .map((entry) => Stack(
                          alignment: Alignment.topRight,
                          children: [
                            Image.network(
                              entry.value,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () => showDialog(
                                context: context,
                                builder: (context) => AlertDialog.adaptive(
                                  title: const Text("Warning"),
                                  content: const Text(
                                      "Sure to remove this image..!"),
                                  actions: [
                                    ElevatedButton(
                                        style: const ButtonStyle(
                                            backgroundColor:
                                                WidgetStatePropertyAll(
                                                    Colors.blue)),
                                        onPressed: () => Get.back(),
                                        child: const Text("No")),
                                    ElevatedButton(
                                        style: const ButtonStyle(
                                            backgroundColor:
                                                WidgetStatePropertyAll(
                                                    Colors.red)),
                                        onPressed: () =>
                                            deleteNetworkImage(entry.key),
                                        child: const Text("Delete"))
                                  ],
                                ),
                              ),
                            )
                          ],
                        ))
                    .toList(),
              ),

              const SizedBox(width: 20), // Add spacing

              GestureDetector(
                onTap: _pickAndUploadImage,
                child: Container(
                  color: Theme.of(context).hintColor,
                  width: 100,
                  height: 100,
                  child: const Icon(Icons.add),
                ),
              ),
            ],
          ),

          // Display loading indicator when uploading
        ],
      ),
    );
  }
}
