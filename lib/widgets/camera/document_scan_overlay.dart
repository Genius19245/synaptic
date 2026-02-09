import 'package:flutter/material.dart';

/// Apple-style document scan overlay: dimmed area outside frame, rounded frame, corner guides, and hint.
class DocumentScanOverlay extends StatelessWidget {
  const DocumentScanOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        const margin = 32.0;
        const aspectRatio = 3 / 4;
        var frameW = w - margin * 2;
        var frameH = frameW / aspectRatio;
        if (frameH > h - margin * 2) {
          frameH = h - margin * 2;
          frameW = frameH * aspectRatio;
        }
        final left = (w - frameW) / 2;
        final top = (h - frameH) / 2;
        final frameRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, frameW, frameH),
          const Radius.circular(12),
        );
        return Stack(
          children: [
            CustomPaint(
              size: Size(w, h),
              painter: ScanGuidePainter(frameRect: frameRect),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: top + frameH + 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Position your document within the frame',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Paints dimmed overlay with cutout for document frame, frame border, and L-shaped corner guides.
class ScanGuidePainter extends CustomPainter {
  ScanGuidePainter({required this.frameRect});

  final RRect frameRect;

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final framePath = Path()..addRRect(frameRect);
    final dimPath = Path.combine(PathOperation.difference, fullPath, framePath);
    canvas.drawPath(
      dimPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..style = PaintingStyle.fill,
    );

    canvas.drawRRect(
      frameRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    const cornerLen = 28.0;
    const cornerStroke = 4.0;
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = cornerStroke
      ..strokeCap = StrokeCap.round;

    final rect = frameRect.outerRect;
    _drawCornerBracket(canvas, paint, rect.topLeft, cornerLen, true, true);
    _drawCornerBracket(canvas, paint, rect.topRight, cornerLen, false, true);
    _drawCornerBracket(canvas, paint, rect.bottomRight, cornerLen, false, false);
    _drawCornerBracket(canvas, paint, rect.bottomLeft, cornerLen, true, false);
  }

  void _drawCornerBracket(Canvas canvas, Paint paint, Offset origin, double len, bool left, bool top) {
    final dx = left ? len : -len;
    final dy = top ? len : -len;
    canvas.drawLine(origin, origin + Offset(dx, 0), paint);
    canvas.drawLine(origin, origin + Offset(0, dy), paint);
  }

  @override
  bool shouldRepaint(covariant ScanGuidePainter oldDelegate) =>
      oldDelegate.frameRect != frameRect;
}
