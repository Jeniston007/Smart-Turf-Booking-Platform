import 'dart:io';

import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

// A model to represent the header video data
class HeaderVideo {
  final String id;
  final String videoUrl;
  final String category;

  HeaderVideo({
    required this.id,
    required this.videoUrl,
    required this.category,
  });

  // Factory constructor to create a HeaderVideo from a Firestore document
  factory HeaderVideo.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return HeaderVideo(
      id: doc.id,
      videoUrl: data['videoUrl'] ?? '',
      category: data['category'] ?? 'General',
    );
  }
}

class HeaderVideoScreen extends StatefulWidget {
  const HeaderVideoScreen({super.key});

  @override
  State<HeaderVideoScreen> createState() => _HeaderVideoScreenState();
}

class _HeaderVideoScreenState extends State<HeaderVideoScreen> {
  final List<HeaderVideo> _headerVideos = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchHeaderVideos();
  }

  // Fetches header videos from the 'header_videos' collection in Firestore
  Future<void> _fetchHeaderVideos() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('header_videos').get();
      if (snapshot.docs.isNotEmpty) {
        _headerVideos.clear();
        for (var doc in snapshot.docs) {
          _headerVideos.add(HeaderVideo.fromFirestore(doc));
        }
      } else {
        _headerVideos.clear();
      }
    } catch (e) {
      _error = 'Failed to load videos: $e';
    }
    setState(() {
      _isLoading = false;
    });
  }

  // Deletes a specific header video from Firestore and Firebase Storage
  Future<void> _deleteHeaderVideo(HeaderVideo video) async {
    try {
      // Delete from Firestore
      await FirebaseFirestore.instance
          .collection('header_videos')
          .doc(video.id)
          .delete();

      // Delete from Firebase Storage
      if (video.videoUrl.isNotEmpty) {
        await FirebaseStorage.instance.refFromURL(video.videoUrl).delete();
      }

      Get.snackbar('Success', 'Header video deleted!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
      _fetchHeaderVideos(); // Refresh the list
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete video: $e',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButtonWidget(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        title: Text(
          'Header Videos',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(FluentIcons.add_circle_20_filled),
            onPressed: () {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) {
                  return _HeaderVideoPickerDialog(
                    existingVideos: _headerVideos,
                    onVideoUploaded: () {
                      _fetchHeaderVideos(); // Refresh list after upload
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text(_error!));
    }
    if (_headerVideos.isEmpty) {
      return Center(
        child: Text(
          'No header videos found. Add one!',
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12.0),
      itemCount: _headerVideos.length,
      itemBuilder: (context, index) {
        return _buildVideoCard(_headerVideos[index]);
      },
    );
  }

  Widget _buildVideoCard(HeaderVideo video) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 12.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Chip(
              label: Text(video.category),
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
            ),
            const SizedBox(height: 12),
            _VideoPreviewWidget(videoUrl: video.videoUrl),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.delete,
                      color: Theme.of(context).colorScheme.error),
                  onPressed: () => _showDeleteConfirmation(video),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(HeaderVideo video) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Video',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        content: Text(
            'Are you sure you want to delete the video for "${video.category}"?',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteHeaderVideo(video);
            },
            child: Text('Delete',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
  }
}

// A widget to display a video preview with a play/pause button
class _VideoPreviewWidget extends StatefulWidget {
  final String videoUrl;

  const _VideoPreviewWidget({required this.videoUrl});

  @override
  _VideoPreviewWidgetState createState() => _VideoPreviewWidgetState();
}

class _VideoPreviewWidgetState extends State<_VideoPreviewWidget> {
  late VideoPlayerController _controller;
  bool _isLoading = true;
  bool _isPlaying = false;
  bool _isMuted = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        setState(() {
          _isLoading = false;
          _controller.setLooping(true);
          _controller.setVolume(0.0); // Mute by default
        });
      }).catchError((error) {
        setState(() {
          _isLoading = false;
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
        _isPlaying = false;
      } else {
        _controller.play();
        _isPlaying = true;
      }
    });
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
      _controller.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _controller.value.isInitialized
              ? Stack(
                  alignment: Alignment.center,
                  children: [
                    AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: VideoPlayer(_controller),
                    ),
                    GestureDetector(
                      onTap: _togglePlay,
                      child: CircleAvatar(
                        backgroundColor: Colors.black.withOpacity(0.5),
                        radius: 30,
                        child: Icon(
                          _isPlaying ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                          size: 40,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: _toggleMute,
                        child: CircleAvatar(
                          backgroundColor: Colors.black.withOpacity(0.5),
                          radius: 18,
                          child: Icon(
                            _isMuted ? Icons.volume_off : Icons.volume_up,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : const Center(
                  child: Icon(
                    Icons.error_outline,
                    color: Colors.white,
                    size: 50,
                  ),
                ),
    );
  }
}

// A dialog for picking and uploading a new header video
class _HeaderVideoPickerDialog extends StatefulWidget {
  final VoidCallback onVideoUploaded;
  final List<HeaderVideo> existingVideos;

  const _HeaderVideoPickerDialog(
      {required this.onVideoUploaded, required this.existingVideos});

  @override
  State<_HeaderVideoPickerDialog> createState() =>
      __HeaderVideoPickerDialogState();
}

class __HeaderVideoPickerDialogState extends State<_HeaderVideoPickerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();
  final List<String> _allCategories = [
    'Cricket',
    'Football',
    'Badminton',
    'Tennis',
    'Swimming'
  ];
  List<String> _availableCategories = [];
  String? _selectedCategory;
  XFile? _selectedVideo;
  bool _isUploading = false;
  VideoPlayerController? _videoPlayerController;
  bool _useUrl = false; // Toggle between file upload and URL

  @override
  void initState() {
    super.initState();
    final usedCategories =
        widget.existingVideos.map((video) => video.category).toSet();
    _availableCategories = _allCategories
        .where((category) => !usedCategories.contains(category))
        .toList();

    if (_availableCategories.isNotEmpty) {
      _selectedCategory = _availableCategories.first;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _videoPlayerController?.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final ImagePicker picker = ImagePicker();
    final XFile? video = await picker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      setState(() {
        _selectedVideo = video;
        _videoPlayerController?.dispose();
        _videoPlayerController =
            VideoPlayerController.file(File(_selectedVideo!.path))
              ..initialize().then((_) {
                setState(() {
                  _videoPlayerController?.setVolume(0.0);
                  _videoPlayerController?.setLooping(true);
                  _videoPlayerController?.play();
                }); // Update UI when controller is initialized
              });
      });
    }
  }

  Future<void> _loadUrlVideo() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    try {
      _videoPlayerController?.dispose();
      _videoPlayerController = VideoPlayerController.networkUrl(Uri.parse(url))
        ..initialize().then((_) {
          setState(() {
            _videoPlayerController?.setVolume(0.0);
            _videoPlayerController?.setLooping(true);
            _videoPlayerController?.play();
          });
        }).catchError((error) {
          Get.snackbar('Error', 'Failed to load video from URL',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.red,
              colorText: Colors.white);
        });
    } catch (e) {
      Get.snackbar('Error', 'Invalid video URL',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
    }
  }

  Future<void> _uploadVideo() async {
    final theme = Theme.of(context);
    if (!_formKey.currentState!.validate() || _selectedCategory == null) {
      Get.snackbar('Error', 'Please select a category.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: theme.colorScheme.tertiaryContainer,
          colorText: theme.colorScheme.onTertiaryContainer);
      return;
    }

    // Validation: Check if a video for the selected category already exists.
    final bool categoryExists = widget.existingVideos
        .any((video) => video.category == _selectedCategory);

    if (categoryExists) {
      Get.snackbar('Error', 'A video for this category already exists.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: theme.colorScheme.errorContainer,
          colorText: theme.colorScheme.onErrorContainer);
      return; // Stop the upload process
    }

    setState(() => _isUploading = true);

    try {
      String downloadUrl;

      if (_useUrl) {
        // Use URL directly
        final url = _urlController.text.trim();
        if (url.isEmpty) {
          Get.snackbar('Error', 'Please enter a video URL.',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: theme.colorScheme.errorContainer,
              colorText: theme.colorScheme.onErrorContainer);
          setState(() => _isUploading = false);
          return;
        }
        downloadUrl = url;
      } else {
        // Upload file to Firebase Storage
        if (_selectedVideo == null) {
          Get.snackbar('Error', 'Please select a video file.',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: theme.colorScheme.errorContainer,
              colorText: theme.colorScheme.onErrorContainer);
          setState(() => _isUploading = false);
          return;
        }

        File videoFile = File(_selectedVideo!.path);
        String fileName =
            'header_videos/${DateTime.now().millisecondsSinceEpoch}_${_selectedVideo!.name}';
        Reference storageRef = FirebaseStorage.instance.ref().child(fileName);

        UploadTask uploadTask = storageRef.putFile(videoFile);
        TaskSnapshot snapshot = await uploadTask;
        downloadUrl = await snapshot.ref.getDownloadURL();
      }

      // Save video metadata to Firestore
      await FirebaseFirestore.instance.collection('header_videos').add({
        'category': _selectedCategory,
        'videoUrl': downloadUrl,
        'uploadedAt': FieldValue.serverTimestamp(),
      });

      setState(() => _isUploading = false);
      Get.snackbar('Success', 'Video added successfully!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
      widget.onVideoUploaded();
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => _isUploading = false);
      Get.snackbar('Error', 'Operation failed: $e',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: theme.colorScheme.errorContainer,
          colorText: theme.colorScheme.onErrorContainer);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_availableCategories.isEmpty) {
      return AlertDialog(
        title: Text('Add Header Video',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        content: Text(
            'All video categories are already filled. Please delete an existing video to add a new one.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text('Add Header Video',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                // initialValue: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Category',
                  labelStyle:
                      TextStyle(color: Theme.of(context).colorScheme.onSurface),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                items: _availableCategories.map((String category) {
                  return DropdownMenuItem<String>(
                    value: category,
                    child: Text(category,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface)),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _selectedCategory = newValue;
                  });
                },
                validator: (value) =>
                    value == null ? 'Please select a category' : null,
              ),
              const SizedBox(height: 24),
              // Toggle between Upload and URL
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Upload File'),
                      selected: !_useUrl,
                      onSelected: (selected) {
                        setState(() {
                          _useUrl = false;
                          _videoPlayerController?.dispose();
                          _videoPlayerController = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Enter URL'),
                      selected: _useUrl,
                      onSelected: (selected) {
                        setState(() {
                          _useUrl = true;
                          _selectedVideo = null;
                          _videoPlayerController?.dispose();
                          _videoPlayerController = null;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Show URL input or File picker based on toggle
              if (_useUrl)
                Column(
                  children: [
                    TextFormField(
                      controller: _urlController,
                      decoration: InputDecoration(
                        labelText: 'Video URL',
                        labelStyle: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface),
                        hintText: 'https://example.com/video.mp4',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.play_circle_outline),
                          onPressed: _loadUrlVideo,
                          tooltip: 'Preview Video',
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a video URL';
                        }
                        if (!Uri.tryParse(value)!.hasAbsolutePath) {
                          return 'Please enter a valid URL';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_videoPlayerController != null &&
                        _videoPlayerController!.value.isInitialized)
                      Column(
                        children: [
                          Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              AspectRatio(
                                aspectRatio:
                                    _videoPlayerController!.value.aspectRatio,
                                child: VideoPlayer(_videoPlayerController!),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Icon(Icons.volume_off,
                                    color: Colors.white.withOpacity(0.7)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Preview',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 12),
                          ),
                        ],
                      ),
                  ],
                )
              else
                _selectedVideo == null
                    ? ElevatedButton.icon(
                        onPressed: _pickVideo,
                        icon: const Icon(Icons.video_library),
                        label: const Text('Select Video File'),
                      )
                    : Column(
                        children: [
                          if (_videoPlayerController != null &&
                              _videoPlayerController!.value.isInitialized)
                            Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                AspectRatio(
                                  aspectRatio:
                                      _videoPlayerController!.value.aspectRatio,
                                  child: VideoPlayer(_videoPlayerController!),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Icon(Icons.volume_off,
                                      color: Colors.white.withOpacity(0.7)),
                                ),
                              ],
                            )
                          else
                            const CircularProgressIndicator(),
                          TextButton(
                            onPressed: _pickVideo,
                            child: const Text('Change Video'),
                          )
                        ],
                      ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isUploading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isUploading ? null : _uploadVideo,
          child: _isUploading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('Upload'),
        ),
      ],
    );
  }
}
