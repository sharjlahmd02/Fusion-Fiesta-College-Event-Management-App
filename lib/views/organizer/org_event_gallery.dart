import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fusion_fiesta_app/services/media_gallery_service.dart';
import 'package:intl/intl.dart';

class EventGalleryPage extends StatefulWidget {
  final String eventId;
  final String eventTitle;
  final String category;
  final DateTime eventDate;

  const EventGalleryPage({
    Key? key,
    required this.eventId,
    required this.eventTitle,
    required this.category,
    required this.eventDate,
  }) : super(key: key);

  @override
  State<EventGalleryPage> createState() => _EventGalleryPageState();
}

class _EventGalleryPageState extends State<EventGalleryPage> {
  final MediaGalleryService _mediaService = MediaGalleryService();
  final ImagePicker _imagePicker = ImagePicker();
  
  List<File> _selectedImages = [];
  bool _isUploading = false;

  // UPLOAD FUNCTIONALITY METHODS
  Future<void> _pickImagesFromGallery() async {
    try {
      final List<XFile>? pickedFiles = await _imagePicker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFiles != null && pickedFiles.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(pickedFiles.map((file) => File(file.path)).toList());
        });
        _showSnackBar('Selected ${pickedFiles.length} images');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick images: $e');
    }
  }

  Future<void> _takePhotoWithCamera() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _selectedImages.add(File(photo.path));
        });
        _showSnackBar('Photo captured');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to take photo: $e');
    }
  }

  Future<void> _uploadSelectedImages() async {
    if (_selectedImages.isEmpty) return;

    setState(() {
      _isUploading = true;
    });

    int successfulUploads = 0;

    for (int i = 0; i < _selectedImages.length; i++) {
      try {
        final file = _selectedImages[i];
        final bytes = await file.readAsBytes();
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

        await _mediaService.uploadMedia(
          eventId: widget.eventId,
          fileBytes: bytes,
          fileName: fileName,
          type: 'image',
        );

        successfulUploads++;
      } catch (e) {
        _showErrorSnackBar('Failed to upload image ${i + 1}: $e');
      }
    }

    setState(() {
      _isUploading = false;
      _selectedImages.clear();
    });

    if (successfulUploads > 0) {
      _showSuccessSnackBar('Successfully uploaded $successfulUploads images to ${widget.eventTitle}');
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _clearAllImages() {
    setState(() {
      _selectedImages.clear();
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Event Gallery'),
        backgroundColor: Color(0xFF6A1B9A),
        foregroundColor: Colors.white,
        // UPLOAD BUTTON IN APP BAR
        actions: [
          if (_selectedImages.isNotEmpty && !_isUploading)
            IconButton(
              icon: Icon(Icons.cloud_upload_rounded),
              onPressed: _uploadSelectedImages,
              tooltip: 'Upload ${_selectedImages.length} Images',
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Event Info
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFF6A1B9A).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.eventTitle,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '${widget.category} • ${DateFormat('MMM dd, yyyy').format(widget.eventDate)}',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),

            SizedBox(height: 20),

            // UPLOAD SECTION
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload Photos',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 16),

                    // UPLOAD BUTTONS
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _pickImagesFromGallery,
                            icon: Icon(Icons.photo_library_rounded),
                            label: Text('Gallery'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF6A1B9A),
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _takePhotoWithCamera,
                            icon: Icon(Icons.camera_alt_rounded),
                            label: Text('Take Photo'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // SELECTED IMAGES PREVIEW
                    if (_selectedImages.isNotEmpty) ...[
                      SizedBox(height: 16),
                      Text('Selected Images (${_selectedImages.length}):'),
                      SizedBox(height: 8),
                      Container(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _selectedImages.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Stack(
                                children: [
                                  Container(
                                    width: 100,
                                    height: 100,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      image: DecorationImage(
                                        image: FileImage(_selectedImages[index]),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: CircleAvatar(
                                      radius: 12,
                                      backgroundColor: Colors.red,
                                      child: IconButton(
                                        icon: Icon(Icons.close, size: 12, color: Colors.white),
                                        onPressed: () => _removeImage(index),
                                        padding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],

                    // UPLOAD PROGRESS
                    if (_isUploading) ...[
                      SizedBox(height: 16),
                      LinearProgressIndicator(),
                      SizedBox(height: 8),
                      Text('Uploading images...', textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
            ),

            SizedBox(height: 20),

            // EXISTING MEDIA
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _mediaService.getMediaByEvent(widget.eventId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Text('No photos uploaded yet for this event'),
                    );
                  }

                  final mediaList = snapshot.data!;

                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: mediaList.length,
                    itemBuilder: (context, index) {
                      final media = mediaList[index];
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(
                            image: NetworkImage(media['url']),
                            fit: BoxFit.cover,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}