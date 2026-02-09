import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/synaptiq_theme.dart';

/// Mind map node data structure
class MindMapNodeData {
  final String id;
  final String title;
  final String? description;
  final List<MindMapNodeData> children;
  final Offset position;
  final Size size;
  final int depth;
  final bool isRoot;
  final MindMapNodeData? parent;

  MindMapNodeData({
    required this.id,
    required this.title,
    this.description,
    required this.children,
    required this.position,
    required this.size,
    required this.depth,
    this.isRoot = false,
    this.parent,
  });
}

/// Custom painter for animated mind map
class MindMapPainter extends CustomPainter {
  final List<MindMapNodeData> nodes;
  final double animationProgress;
  final String layoutStyle;
  final Color primaryColor;
  final Color backgroundColor;

  MindMapPainter({
    required this.nodes,
    this.animationProgress = 1.0,
    this.layoutStyle = 'radial',
    this.primaryColor = const Color(0xFF6366F1),
    this.backgroundColor = Colors.white,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (nodes.isEmpty) return;

    // Draw connections first (behind nodes)
    _drawConnections(canvas);

    // Draw nodes
    for (final node in nodes) {
      if (animationProgress >= node.depth * 0.2) {
        final nodeProgress = math.min(
          1.0,
          (animationProgress - node.depth * 0.2) / 0.3,
        );
        _drawNode(canvas, node, nodeProgress);
      }
    }
  }

  void _drawConnections(Canvas canvas) {
    for (final node in nodes) {
      if (node.isRoot || node.depth == 0) continue;

      // Use parent reference directly
      final parent = node.parent;
      if (parent == null) continue;

      final parentCenter = Offset(
        parent.position.dx + parent.size.width / 2,
        parent.position.dy + parent.size.height / 2,
      );
      final nodeCenter = Offset(
        node.position.dx + node.size.width / 2,
        node.position.dy + node.size.height / 2,
      );

      // Only draw if both nodes are visible
      final parentVisible = animationProgress >= parent.depth * 0.2;
      final nodeVisible = animationProgress >= node.depth * 0.2;
      if (parentVisible && nodeVisible) {
        // Spider diagram uses straight legs; radial uses curved
        final useStraightLine = layoutStyle == 'spider' || layoutStyle != 'radial';
        // Glow behind line (so it stands out on dark backgrounds)
        final glowPaint = Paint()
          ..color = primaryColor.withValues(alpha: 0.25)
          ..strokeWidth = 5.0
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
        if (useStraightLine) {
          _drawStraightConnection(canvas, glowPaint, parentCenter, nodeCenter);
        } else {
          _drawCurvedConnection(canvas, glowPaint, parentCenter, nodeCenter);
        }
        // Main connection line (clearly visible)
        final connectionPaint = Paint()
          ..color = primaryColor.withValues(alpha: 0.85)
          ..strokeWidth = layoutStyle == 'spider' ? 2.8 : 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        if (useStraightLine) {
          _drawStraightConnection(canvas, connectionPaint, parentCenter, nodeCenter);
        } else {
          _drawCurvedConnection(canvas, connectionPaint, parentCenter, nodeCenter);
        }
      }
    }
  }

  void _drawCurvedConnection(
    Canvas canvas,
    Paint paint,
    Offset start,
    Offset end,
  ) {
    // Calculate distance and angle
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final distance = math.sqrt(dx * dx + dy * dy);
    
    // Create a smoother curve based on distance
    final curveHeight = distance * 0.15;
    final controlPoint = Offset(
      (start.dx + end.dx) / 2,
      (start.dy + end.dy) / 2 - curveHeight,
    );

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(controlPoint.dx, controlPoint.dy, end.dx, end.dy);

    canvas.drawPath(path, paint);
  }

  void _drawStraightConnection(
    Canvas canvas,
    Paint paint,
    Offset start,
    Offset end,
  ) {
    canvas.drawLine(start, end, paint);
  }

  void _drawNode(Canvas canvas, MindMapNodeData node, double progress) {
    final rect = Rect.fromLTWH(
      node.position.dx,
      node.position.dy,
      node.size.width * progress,
      node.size.height * progress,
    );

    // Draw enhanced shadow with multiple layers
    final shadowPaint1 = Paint()
      ..color = Colors.black.withValues(alpha: 0.08 * progress)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 * progress);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(16)),
      shadowPaint1,
    );
    
    final shadowPaint2 = Paint()
      ..color = primaryColor.withValues(alpha: 0.1 * progress)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * progress);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(16)),
      shadowPaint2,
    );

    // Draw node background with beautiful gradient
    if (node.isRoot) {
      final gradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primaryColor,
          primaryColor.withValues(alpha: 0.9),
          primaryColor.withValues(alpha: 0.8),
        ],
        stops: const [0.0, 0.5, 1.0],
      );
      final backgroundPaint = Paint()
        ..shader = gradient.createShader(rect)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(16)),
        backgroundPaint,
      );
    } else {
      final gradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white,
          Colors.grey.shade50,
          Colors.white,
        ],
        stops: const [0.0, 0.5, 1.0],
      );
      final backgroundPaint = Paint()
        ..shader = gradient.createShader(rect)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(16)),
        backgroundPaint,
      );
    }

    // Draw enhanced border with gradient effect
    final borderPaint = Paint()
      ..color = node.isRoot
          ? Colors.white.withValues(alpha: 0.4)
          : primaryColor.withValues(alpha: 0.7)
      ..strokeWidth = node.isRoot ? 4.0 : 3.0
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(16)),
      borderPaint,
    );
  }


  @override
  bool shouldRepaint(MindMapPainter oldDelegate) {
    return oldDelegate.animationProgress != animationProgress ||
        oldDelegate.nodes != nodes ||
        oldDelegate.layoutStyle != layoutStyle;
  }
}

/// Animated mind map widget using custom painter
class PainterMindMap extends StatefulWidget {
  const PainterMindMap({
    super.key,
    required this.mindMapData,
    this.layoutInfo,
  });

  final Map<String, dynamic> mindMapData;
  final Map<String, dynamic>? layoutInfo;

  @override
  State<PainterMindMap> createState() => _PainterMindMapState();
}

class _PainterMindMapState extends State<PainterMindMap>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  List<MindMapNodeData> _nodes = [];
  String _layoutStyle = 'radial';
  double _scale = 1.0;
  Offset _panOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );

    _parseMindMapData();
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _parseMindMapData() {
    Map<String, dynamic> data;
    if (widget.mindMapData.containsKey('mindMap')) {
      data = widget.mindMapData['mindMap'] as Map<String, dynamic>;
    } else {
      data = widget.mindMapData;
    }

    // Spider diagram: topic in middle, straight legs to each key fact (first level only)
    _layoutStyle = widget.layoutInfo?['layoutStyle'] as String? ?? 'spider';

    final rootTitle = data['title'] as String? ?? 'Topic';
    final children = data['children'] as List? ?? [];

    // Calculate layout (spider = root + first-level facts only, with straight legs)
    _nodes = _calculateLayout(rootTitle, children);
  }

  List<MindMapNodeData> _calculateLayout(
    String rootTitle,
    List children,
  ) {
    final nodes = <MindMapNodeData>[];
    final textPainter = TextPainter(
      text: TextSpan(
        text: rootTitle,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
    );
    textPainter.layout(maxWidth: 220);
    final rootSize = Size(
      math.max(160.0, textPainter.width + 40),
      math.max(60.0, textPainter.height + 28),
    );

    // Root node at center
    final rootNode = MindMapNodeData(
      id: 'root',
      title: rootTitle,
      children: [],
      position: Offset.zero, // Will be centered
      size: rootSize,
      depth: 0,
      isRoot: true,
      parent: null,
    );
    nodes.add(rootNode);

    // Calculate positions for children (spider: only first-level key facts in a circle)
    if (children.isNotEmpty) {
      final childNodes = _buildChildNodes(children, rootNode, 1);
      nodes.addAll(childNodes);
    }

    return nodes;
  }

  /// Builds child nodes. In spider layout, only first-level facts are shown (no grandchildren).
  List<MindMapNodeData> _buildChildNodes(
    List children,
    MindMapNodeData parent,
    int depth,
  ) {
    final nodes = <MindMapNodeData>[];
    final childCount = children.length;
    final angleStep = (2 * math.pi) / childCount;
    final isSpider = _layoutStyle == 'spider';

    for (int i = 0; i < children.length; i++) {
      if (children[i] is! Map<String, dynamic>) continue;
      final childData = children[i] as Map<String, dynamic>;
      final title = childData['title'] as String? ?? '';
      if (title.isEmpty) continue;

      // Calculate size with optimal spacing
      final textPainter = TextPainter(
        text: TextSpan(
          text: title,
          style: TextStyle(
            fontSize: depth == 1 ? 16 : 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            height: 1.4,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 3,
      );
      textPainter.layout(maxWidth: 200);
      final nodeSize = Size(
        math.max(140.0, textPainter.width + 36),
        math.max(52.0, textPainter.height + 24),
      );

      // Spider and radial: place key facts in a circle around the topic
      Offset position;
      if (isSpider || _layoutStyle == 'radial') {
        final angle = i * angleStep;
        final radius = isSpider ? 220.0 : (250.0 + (depth - 1) * 200.0);
        position = Offset(
          math.cos(angle) * radius,
          math.sin(angle) * radius,
        );
      } else {
        final spacing = 280.0;
        final startX = -(childCount - 1) * spacing / 2;
        position = Offset(
          startX + i * spacing,
          depth * 160.0,
        );
      }

      final childNode = MindMapNodeData(
        id: childData['id'] as String? ?? 'node_$i',
        title: title,
        description: childData['description'] as String?,
        children: [],
        position: position,
        size: nodeSize,
        depth: depth,
        parent: parent,
      );

      // Spider diagram: only first-level facts (no grandchildren)
      if (!isSpider) {
        final grandchildren = childData['children'] as List?;
        if (grandchildren != null && grandchildren.isNotEmpty) {
          final grandchildNodes = _buildChildNodes(
            grandchildren,
            childNode,
            depth + 1,
          );
          nodes.addAll(grandchildNodes);
        }
      }

      nodes.add(childNode);
    }

    return nodes;
  }

  @override
  Widget build(BuildContext context) {
    // Check if we have an AI-generated image
    final imageUrl = widget.mindMapData['imageUrl'] as String?;
    
    if (imageUrl != null && imageUrl.isNotEmpty) {
      // Display AI-generated image
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.grey.shade50,
              Colors.white,
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: InteractiveViewer(
            minScale: 0.3,
            maxScale: 3.0,
            boundaryMargin: const EdgeInsets.all(50),
            child: _buildImageWidget(imageUrl),
          ),
        ),
      );
    }
    
    // Fallback to animated painter if no image
    if (_nodes.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'Mind map structure is being generated...',
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            SynaptiqTheme.primary.withValues(alpha: 0.02),
            Colors.white,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth > 0 && constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.of(context).size.width,
            constraints.maxHeight > 0 && constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : MediaQuery.of(context).size.height * 0.6,
          );

          // Center the root node
          final center = Offset(size.width / 2, size.height / 2);
          final nodeMap = <String, MindMapNodeData>{};
          final adjustedNodes = <MindMapNodeData>[];
          
          // First pass: create all adjusted nodes with null parents
          for (final node in _nodes) {
            final adjustedNode = MindMapNodeData(
              id: node.id,
              title: node.title,
              description: node.description,
              children: node.children,
              position: node.isRoot
                  ? Offset(
                      center.dx - node.size.width / 2,
                      center.dy - node.size.height / 2,
                    )
                  : Offset(
                      center.dx + node.position.dx - node.size.width / 2,
                      center.dy + node.position.dy - node.size.height / 2,
                    ),
              size: node.size,
              depth: node.depth,
              isRoot: node.isRoot,
              parent: null, // Will be set in second pass
            );
            nodeMap[node.id] = adjustedNode;
            adjustedNodes.add(adjustedNode);
          }
          
          // Second pass: set parent references
          for (int i = 0; i < _nodes.length; i++) {
            final originalNode = _nodes[i];
            if (originalNode.parent != null) {
              final parentId = originalNode.parent!.id;
              final updatedNode = MindMapNodeData(
                id: adjustedNodes[i].id,
                title: adjustedNodes[i].title,
                description: adjustedNodes[i].description,
                children: adjustedNodes[i].children,
                position: adjustedNodes[i].position,
                size: adjustedNodes[i].size,
                depth: adjustedNodes[i].depth,
                isRoot: adjustedNodes[i].isRoot,
                parent: nodeMap[parentId],
              );
              adjustedNodes[i] = updatedNode;
              nodeMap[updatedNode.id] = updatedNode;
            }
          }

          return AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return InteractiveViewer(
                minScale: 0.3,
                maxScale: 3.0,
                boundaryMargin: const EdgeInsets.all(50),
                child: CustomPaint(
                  size: size,
                  painter: MindMapPainter(
                    nodes: adjustedNodes,
                    animationProgress: _animation.value,
                    layoutStyle: _layoutStyle,
                    primaryColor: SynaptiqTheme.primary,
                  ),
                  child: Stack(
                    children: adjustedNodes.map((node) {
                      if (_animation.value < node.depth * 0.2) {
                        return const SizedBox.shrink();
                      }
                      final nodeProgress = math.min(
                        1.0,
                        (_animation.value - node.depth * 0.2) / 0.3,
                      );
                      return Positioned(
                        left: node.position.dx,
                        top: node.position.dy,
                        width: node.size.width * nodeProgress,
                        height: node.size.height * nodeProgress,
                        child: Opacity(
                          opacity: nodeProgress,
                          child: _buildNodeWidget(node),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildNodeWidget(MindMapNodeData node) {
    final keywords = _extractKeywords(node.title);
    final isRoot = node.isRoot;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isRoot ? 20 : 18,
        vertical: isRoot ? 16 : 14,
      ),
      decoration: BoxDecoration(
        gradient: isRoot
            ? LinearGradient(
                colors: [
                  SynaptiqTheme.primary,
                  SynaptiqTheme.primary.withValues(alpha: 0.9),
                  SynaptiqTheme.primary.withValues(alpha: 0.85),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0.0, 0.5, 1.0],
              )
            : LinearGradient(
                colors: [
                  Colors.white,
                  Colors.grey.shade50,
                  Colors.white,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0.0, 0.5, 1.0],
              ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRoot
              ? Colors.white.withValues(alpha: 0.5)
              : SynaptiqTheme.primary.withValues(alpha: 0.7),
          width: isRoot ? 4.0 : 3.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isRoot
                ? SynaptiqTheme.primary.withValues(alpha: 0.4)
                : Colors.black.withValues(alpha: 0.15),
            blurRadius: isRoot ? 12 : 8,
            offset: const Offset(0, 4),
            spreadRadius: isRoot ? 2 : 1,
          ),
          BoxShadow(
            color: isRoot
                ? SynaptiqTheme.primary.withValues(alpha: 0.2)
                : Colors.black.withValues(alpha: 0.08),
            blurRadius: isRoot ? 6 : 4,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: _buildNodeContent(node.title, keywords, isRoot),
    );
  }

  List<String> _extractKeywords(String text) {
    final words = text.split(' ');
    final keywords = <String>[];

    for (final word in words) {
      final cleanWord = word.trim().replaceAll(RegExp(r'[^\w]'), '');
      if (cleanWord.length > 3) {
        if (cleanWord[0].toUpperCase() == cleanWord[0] ||
            _isStudyKeyword(cleanWord.toLowerCase())) {
          keywords.add(cleanWord);
        }
      }
    }

    return keywords;
  }

  bool _isStudyKeyword(String word) {
    final studyKeywords = [
      'concept', 'theory', 'principle', 'law', 'formula', 'equation',
      'process', 'mechanism', 'function', 'structure', 'system',
      'method', 'technique', 'approach', 'model', 'framework',
      'definition', 'example', 'application', 'analysis', 'evaluation',
    ];
    return studyKeywords.contains(word.toLowerCase());
  }

  Widget _buildNodeContent(String label, List<String> keywords, bool isRoot) {
    if (keywords.isEmpty || label.length < 15) {
      return Text(
        label,
        style: TextStyle(
          color: isRoot ? Colors.white : SynaptiqTheme.primary,
          fontSize: isRoot ? 22 : 16,
          fontWeight: isRoot ? FontWeight.bold : FontWeight.w700,
          letterSpacing: 0.4,
          height: 1.4,
          shadows: isRoot
              ? [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ]
              : null,
        ),
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      );
    }

    final spans = <TextSpan>[];
    final words = label.split(' ');

    for (final word in words) {
      final cleanWord = word.replaceAll(RegExp(r'[^\w]'), '');
      final isKeyword = keywords.any((kw) =>
          cleanWord.toLowerCase() == kw.toLowerCase());

      spans.add(TextSpan(
        text: '$word ',
        style: TextStyle(
          color: isRoot
              ? (isKeyword ? Colors.yellow.shade200 : Colors.white)
              : (isKeyword ? SynaptiqTheme.primary : Colors.grey.shade700),
          fontSize: isRoot ? 22 : 16,
          fontWeight: isKeyword
              ? FontWeight.bold
              : (isRoot ? FontWeight.w600 : FontWeight.w600),
          letterSpacing: 0.4,
          height: 1.4,
          shadows: isRoot && !isKeyword
              ? [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ]
              : null,
          backgroundColor: isKeyword && !isRoot
              ? SynaptiqTheme.primary.withValues(alpha: 0.18)
              : null,
        ),
      ));
    }

    return RichText(
      text: TextSpan(children: spans),
      textAlign: TextAlign.center,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildImageWidget(String imageUrl) {
    // Handle different image URL formats
    if (imageUrl.startsWith('data:image')) {
      // Base64 image
      final base64String = imageUrl.split(',')[1];
      final imageBytes = base64Decode(base64String);
      return Image.memory(
        imageBytes,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return _buildErrorWidget('Failed to load image');
        },
      );
    } else {
      // Network image
      return Image.network(
        imageUrl,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded /
                      loadingProgress.expectedTotalBytes!
                  : null,
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildErrorWidget('Failed to load image');
        },
      );
    }
  }

  Widget _buildErrorWidget(String message) {
    return Container(
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
