import 'package:flutter/material.dart';

/// Placeholder box for images (topic overview, video thumb, etc.).
class PlaceholderImage extends StatelessWidget {
  const PlaceholderImage({
    super.key,
    this.height = 120,
    this.width,
  });

  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: const Color(0xFFE0E0E0),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Icon(Icons.image_outlined, size: 40, color: Color(0xFF9E9E9E)),
      ),
    );
  }
}
