import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

/// Image Service Provider
final imageServiceProvider = Provider<ImageService>((ref) {
  return ImageService();
});

/// Image Service
/// 
/// Handles:
/// - Image picking from camera and gallery
/// - Image cropping
/// - Image compression
/// - File size validation
/// - Converting XFile to file path
class ImageService {
  final ImagePicker _imagePicker = ImagePicker();

  /// Pick image from camera
  /// 
  /// **Returns:** XFile of the captured image, or null if cancelled
  /// 
  /// **Throws:** Exception if camera permission denied or camera unavailable
  Future<XFile?> pickImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90, // High quality for initial capture
        maxWidth: 4000, // Max dimension as per API spec
        maxHeight: 4000,
      );
      return image;
    } catch (e) {
      throw Exception('Failed to capture image: ${e.toString()}');
    }
  }

  /// Pick image from gallery
  /// 
  /// **Returns:** XFile of the selected image, or null if cancelled
  /// 
  /// **Throws:** Exception if gallery permission denied or selection failed
  Future<XFile?> pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90, // High quality for initial selection
        maxWidth: 4000, // Max dimension as per API spec
        maxHeight: 4000,
      );
      return image;
    } catch (e) {
      throw Exception('Failed to select image from gallery: ${e.toString()}');
    }
  }

  /// Crop image
  /// 
  /// **Parameters:**
  /// - `imagePath`: Path to the image file to crop
  /// - `aspectRatio`: Optional aspect ratio for cropping (default: free form)
  /// 
  /// **Returns:** Cropped image file path, or null if cancelled or if cropping fails
  /// 
  /// **Note:** If cropping fails, returns null (original image can still be used)
  Future<String?> cropImage(
    String imagePath, {
    CropAspectRatio? aspectRatio,
  }) async {
    try {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: imagePath,
        aspectRatio: aspectRatio,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 85, // Good balance between quality and size
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Image',
            toolbarColor: const Color(0xFF2196F3),
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: aspectRatio != null,
          ),
          IOSUiSettings(
            title: 'Crop Image',
            aspectRatioLockEnabled: aspectRatio != null,
            resetAspectRatioEnabled: aspectRatio == null,
          ),
        ],
      );

      return croppedFile?.path;
    } catch (e) {
      // Return null if cropping fails - allow user to proceed with original image
      // This prevents crashes if UCropActivity is not properly configured
      return null;
    }
  }

  /// Compress image if it exceeds the maximum size
  /// 
  /// **Parameters:**
  /// - `imagePath`: Path to the image file
  /// - `maxSizeMB`: Maximum file size in MB (default: 10MB)
  /// - `targetQuality`: Starting quality for compression (default: 85)
  /// 
  /// **Returns:** Path to compressed image (may be same file if already under limit)
  /// 
  /// **Note:** This is a simple implementation. For better compression,
  /// consider using the `flutter_image_compress` package in the future.
  Future<String> compressImageIfNeeded(
    String imagePath, {
    int maxSizeMB = 10,
    int targetQuality = 85,
  }) async {
    final file = File(imagePath);
    final fileSize = await file.length();
    final maxSizeBytes = maxSizeMB * 1024 * 1024;

    // If file is already under the limit, return as is
    if (fileSize <= maxSizeBytes) {
      return imagePath;
    }

    // For now, we'll rely on image_cropper's compression
    // which already applies compression during cropping
    // If further compression is needed, we can implement it here
    // or suggest using flutter_image_compress package

    // Check again after cropping compression
    final currentSize = await file.length();
    if (currentSize > maxSizeBytes) {
      throw Exception(
        'Image is too large (${(currentSize / 1024 / 1024).toStringAsFixed(2)} MB). '
        'Please select a smaller image or crop it to reduce size.',
      );
    }

    return imagePath;
  }

  /// Validate image file size
  /// 
  /// **Parameters:**
  /// - `imagePath`: Path to the image file
  /// - `maxSizeMB`: Maximum file size in MB (default: 10MB)
  /// 
  /// **Throws:** Exception if file exceeds max size
  Future<void> validateImageSize(
    String imagePath, {
    int maxSizeMB = 10,
  }) async {
    final file = File(imagePath);
    
    if (!await file.exists()) {
      throw Exception('Image file does not exist: $imagePath');
    }

    final fileSize = await file.length();
    final maxSizeBytes = maxSizeMB * 1024 * 1024;

    if (fileSize > maxSizeBytes) {
      throw Exception(
        'Image file is too large (${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB). '
        'Maximum allowed size is $maxSizeMB MB.',
      );
    }
  }

  /// Get file path from XFile
  /// 
  /// **Parameters:**
  /// - `xFile`: XFile from image picker
  /// 
  /// **Returns:** File path as String
  String getFilePathFromXFile(XFile xFile) {
    return xFile.path;
  }

  /// Pick, crop, and prepare image for upload
  /// 
  /// **Parameters:**
  /// - `source`: ImageSource.camera or ImageSource.gallery
  /// - `cropAspectRatio`: Optional aspect ratio for cropping
  /// 
  /// **Returns:** File path of the processed image ready for upload
  /// 
  /// **Flow:**
  /// 1. Pick image from camera or gallery
  /// 2. Crop image (optional)
  /// 3. Validate file size
  /// 4. Return file path
  Future<String?> pickAndProcessImage({
    required ImageSource source,
    CropAspectRatio? cropAspectRatio,
  }) async {
    try {
      // Step 1: Pick image
      XFile? pickedImage;
      if (source == ImageSource.camera) {
        pickedImage = await pickImageFromCamera();
      } else {
        pickedImage = await pickImageFromGallery();
      }

      if (pickedImage == null) {
        return null; // User cancelled
      }

      String imagePath = pickedImage.path;

      // Step 2: Crop image (optional, but recommended for better UX)
      // If cropping fails, continue with original image
      try {
        if (cropAspectRatio != null) {
          final croppedPath = await cropImage(imagePath, aspectRatio: cropAspectRatio);
          if (croppedPath != null) {
            imagePath = croppedPath;
          }
        } else {
          // Still offer cropping even without aspect ratio
          final croppedPath = await cropImage(imagePath);
          if (croppedPath != null) {
            imagePath = croppedPath;
          }
        }
      } catch (e) {
        // If cropping fails, continue with original image
        // This prevents crashes if image cropper is not properly configured
      }

      // Step 3: Validate file size
      await validateImageSize(imagePath);

      // Step 4: Compress if needed (crop already applies compression)
      final finalPath = await compressImageIfNeeded(imagePath);

      return finalPath;
    } catch (e) {
      rethrow;
    }
  }

  /// Delete temporary image file
  /// 
  /// **Parameters:**
  /// - `imagePath`: Path to the image file to delete
  /// 
  /// **Note:** Useful for cleaning up temporary files
  Future<void> deleteImageFile(String imagePath) async {
    try {
      final file = File(imagePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      // Silently fail - file cleanup is not critical
      // Log error in production if needed
    }
  }
}
