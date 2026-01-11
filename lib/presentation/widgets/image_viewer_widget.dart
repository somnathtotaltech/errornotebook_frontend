import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/utils/constants.dart';

/// Image Viewer Widget
/// 
/// Displays network images with:
/// - Cached network image loading
/// - Pinch-to-zoom functionality
/// - Loading placeholder
/// - Error handling
/// - Full-screen option
class ImageViewerWidget extends StatelessWidget {
  final String? imageUrl;
  final String? placeholderText;
  final double? height;
  final double? width;
  final BoxFit fit;
  final bool enableFullScreen;

  const ImageViewerWidget({
    super.key,
    required this.imageUrl,
    this.placeholderText,
    this.height,
    this.width,
    this.fit = BoxFit.contain,
    this.enableFullScreen = true,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return _buildPlaceholder(
        context,
        icon: Icons.image_not_supported,
        text: placeholderText ?? 'No image available',
      );
    }

    return GestureDetector(
      onTap: enableFullScreen
          ? () => _showFullScreenImage(context, imageUrl!)
          : null,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
          color: Theme.of(context).colorScheme.surfaceVariant,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 4.0,
            child: CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: fit,
              placeholder: (context, url) => Container(
                color: Theme.of(context).colorScheme.surfaceVariant,
                child: Center(
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              errorWidget: (context, url, error) => _buildPlaceholder(
                context,
                icon: Icons.broken_image,
                text: 'Failed to load image',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context, {required IconData icon, required String text}) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
        color: Theme.of(context).colorScheme.surfaceVariant,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: UIConstants.iconXLarge,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: UIConstants.paddingSmall),
          Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.contain,
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                errorWidget: (context, url, error) => const Center(
                  child: Icon(
                    Icons.broken_image,
                    color: Colors.white,
                    size: 64,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
