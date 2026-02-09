import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shimmer/shimmer.dart';
import '../../theme/synaptiq_theme.dart';

/// Beautiful SVG-based mind map widget
class SvgMindMap extends StatefulWidget {
  const SvgMindMap({
    super.key,
    required this.mindMapData,
    this.layoutInfo,
  });

  final Map<String, dynamic> mindMapData;
  final Map<String, dynamic>? layoutInfo;

  @override
  State<SvgMindMap> createState() => _SvgMindMapState();
}

class _SvgMindMapState extends State<SvgMindMap>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  final List<Map<String, dynamic>> _nodes = [];
  final List<Map<String, dynamic>> _connections = [];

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

    final rootTitle = data['title'] as String? ?? 'Topic';
    final children = data['children'] as List? ?? [];

    _buildMindMapStructure(rootTitle, children);
  }

  void _buildMindMapStructure(String rootTitle, List children) {
    _nodes.clear();
    _connections.clear();

    // Root node at center
    _nodes.add({
      'id': 'root',
      'title': rootTitle,
      'x': 0.0,
      'y': 0.0,
      'isRoot': true,
      'depth': 0,
    });

    // Build child nodes
    _buildChildNodes(children, 'root', 0.0, 0.0, 1);
  }

  void _buildChildNodes(
    List children,
    String parentId,
    double parentX,
    double parentY,
    int depth,
  ) {
    if (children.isEmpty) return;

    final childCount = children.length;
    final angleStep = (2 * math.pi) / childCount;
    final radius = 250.0 + (depth - 1) * 200.0;

    for (int i = 0; i < children.length; i++) {
      if (children[i] is! Map<String, dynamic>) continue;
      final childData = children[i] as Map<String, dynamic>;
      final title = childData['title'] as String? ?? '';
      if (title.isEmpty) continue;

      final angle = i * angleStep;
      final x = parentX + math.cos(angle) * radius;
      final y = parentY + math.sin(angle) * radius;
      final nodeId = 'node_${depth}_$i';

      _nodes.add({
        'id': nodeId,
        'title': title,
        'x': x,
        'y': y,
        'isRoot': false,
        'depth': depth,
      });

      _connections.add({
        'from': parentId,
        'to': nodeId,
        'fromX': parentX,
        'fromY': parentY,
        'toX': x,
        'toY': y,
      });

      // Recursively add grandchildren
      final grandchildren = childData['children'] as List?;
      if (grandchildren != null && grandchildren.isNotEmpty) {
        _buildChildNodes(grandchildren, nodeId, x, y, depth + 1);
      }
    }
  }

  String _generateSvg(double width, double height) {
    final buffer = StringBuffer();
    buffer.writeln(
        '<svg width="$width" height="$height" xmlns="http://www.w3.org/2000/svg">');
    buffer.writeln('<defs>');
    
    // Gradient definitions
    buffer.writeln('''
      <linearGradient id="rootGradient" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" style="stop-color:${_colorToHex(SynaptiqTheme.primary)};stop-opacity:1" />
        <stop offset="50%" style="stop-color:${_colorToHex(SynaptiqTheme.primary.withValues(alpha: 0.9))};stop-opacity:1" />
        <stop offset="100%" style="stop-color:${_colorToHex(SynaptiqTheme.primary.withValues(alpha: 0.85))};stop-opacity:1" />
      </linearGradient>
      <linearGradient id="nodeGradient" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" style="stop-color:#FFFFFF;stop-opacity:1" />
        <stop offset="50%" style="stop-color:#F5F5F5;stop-opacity:1" />
        <stop offset="100%" style="stop-color:#FFFFFF;stop-opacity:1" />
      </linearGradient>
      <filter id="shadow">
        <feGaussianBlur in="SourceAlpha" stdDeviation="4"/>
        <feOffset dx="0" dy="4" result="offsetblur"/>
        <feComponentTransfer>
          <feFuncA type="linear" slope="0.3"/>
        </feComponentTransfer>
        <feMerge>
          <feMergeNode/>
          <feMergeNode in="SourceGraphic"/>
        </feMerge>
      </filter>
    ''');

    buffer.writeln('</defs>');

    // Calculate center offset
    final centerX = width / 2;
    final centerY = height / 2;

    // Draw connections first
    for (final connection in _connections) {
      final fromX = centerX + (connection['fromX'] as double);
      final fromY = centerY + (connection['fromY'] as double);
      final toX = centerX + (connection['toX'] as double);
      final toY = centerY + (connection['toY'] as double);

      // Curved connection
      final midX = (fromX + toX) / 2;
      final midY = (fromY + toY) / 2 - 40;
      
      buffer.writeln(
          '<path d="M $fromX $fromY Q $midX $midY $toX $toY" '
          'stroke="${_colorToHex(SynaptiqTheme.primary.withValues(alpha: 0.4))}" '
          'stroke-width="3" fill="none" stroke-linecap="round"/>');
    }

    // Draw nodes
    for (final node in _nodes) {
      final x = centerX + (node['x'] as double);
      final y = centerY + (node['y'] as double);
      final isRoot = node['isRoot'] as bool;
      final title = node['title'] as String;

      // Node rectangle
      final nodeWidth = math.max(140.0, title.length * 8.0 + 40);
      final nodeHeight = 60.0;
      final rx = 16.0;

      buffer.writeln(
          '<rect x="${x - nodeWidth / 2}" y="${y - nodeHeight / 2}" '
          'width="$nodeWidth" height="$nodeHeight" rx="$rx" '
          'fill="${isRoot ? 'url(#rootGradient)' : 'url(#nodeGradient)'}" '
          'stroke="${isRoot ? '#FFFFFF' : _colorToHex(SynaptiqTheme.primary.withValues(alpha: 0.7))}" '
          'stroke-width="${isRoot ? 4 : 3}" '
          'filter="url(#shadow)" '
          'style="cursor: pointer;"/>');

      // Node text with better styling
      final words = title.split(' ');
      final fontSize = isRoot ? 20 : 15;
      final lineHeight = fontSize * 1.4;
      
      buffer.writeln('<text x="$x" y="${y - (words.length > 1 ? lineHeight / 2 : 0)}" '
          'text-anchor="middle" '
          'font-family="Roboto, -apple-system, sans-serif" '
          'font-size="$fontSize" '
          'font-weight="bold" '
          'fill="${isRoot ? '#FFFFFF' : _colorToHex(SynaptiqTheme.primary)}" '
          'letter-spacing="0.5">');
      
      if (words.length <= 2) {
        buffer.writeln('<tspan x="$x" dy="0">${_escapeXml(title)}</tspan>');
      } else {
        // Split into multiple lines
        final midPoint = (words.length / 2).ceil();
        final line1 = words.sublist(0, midPoint).join(' ');
        final line2 = words.sublist(midPoint).join(' ');
        buffer.writeln('<tspan x="$x" dy="${-lineHeight / 2}">${_escapeXml(line1)}</tspan>');
        buffer.writeln('<tspan x="$x" dy="$lineHeight">${_escapeXml(line2)}</tspan>');
      }
      buffer.writeln('</text>');
    }

    buffer.writeln('</svg>');
    return buffer.toString();
  }

  String _colorToHex(Color color) {
    final argb = color.value;
    return '#${argb.toRadixString(16).substring(2, 8).toUpperCase()}';
  }

  String _escapeXml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  @override
  Widget build(BuildContext context) {
    if (_nodes.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        alignment: Alignment.center,
        child: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: 150,
                height: 20,
                color: Colors.white,
              ),
            ],
          ),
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
                : MediaQuery.of(context).size.height * 0.7,
          );

          return AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return InteractiveViewer(
                minScale: 0.3,
                maxScale: 3.0,
                boundaryMargin: const EdgeInsets.all(50),
                child: Opacity(
                  opacity: _animation.value,
                  child: SvgPicture.string(
                    _generateSvg(size.width, size.height),
                    width: size.width,
                    height: size.height,
                    fit: BoxFit.contain,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
