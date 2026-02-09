import 'package:flutter/material.dart';
import 'package:graphview/graphview.dart';
import '../../theme/synaptiq_theme.dart';

/// Interactive mind map widget using GraphView with AI-determined layout
class GraphViewMindMap extends StatelessWidget {
  const GraphViewMindMap({
    super.key,
    required this.mindMapData,
    this.layoutInfo,
  });

  final Map<String, dynamic> mindMapData;
  final Map<String, dynamic>? layoutInfo;

  @override
  Widget build(BuildContext context) {
    try {
      final graph = _buildGraph(mindMapData);
      final layout = _getLayout(layoutInfo);
      
      // Check if graph has nodes
      final nodeCount = graph.nodeCount();
      if (nodeCount.toInt() == 0) {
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
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.grey.shade50,
              Colors.white,
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final mediaQuery = MediaQuery.of(context);
            final screenWidth = mediaQuery.size.width;
            final screenHeight = mediaQuery.size.height;
            
            // Use constraints if available, otherwise use MediaQuery with safe margins
            final width = constraints.maxWidth > 0 && constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : (screenWidth * 0.9).clamp(300.0, 1200.0);
            final height = constraints.maxHeight > 0 && constraints.maxHeight.isFinite
                ? constraints.maxHeight.toDouble()
                : (screenHeight * 0.5).clamp(400.0, 800.0);
            
            return SizedBox(
              width: width,
              height: height,
              child: ClipRect(
                clipBehavior: Clip.hardEdge,
                child: InteractiveViewer(
                  minScale: 0.3,
                  maxScale: 3.0,
                  boundaryMargin: const EdgeInsets.all(50),
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: GraphView(
                      graph: graph,
                      algorithm: layout,
                      builder: (node) {
                        return _buildNodeWidget(node);
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    } catch (e) {
      // Return error widget if rendering fails
      return Container(
        padding: const EdgeInsets.all(32),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
            const SizedBox(height: 16),
            Text(
              'Error rendering mind map: ${e.toString()}',
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
  }

  Graph _buildGraph(Map<String, dynamic> data) {
    final graph = Graph();
    final nodeMap = <String, Node>{};
    
    // Handle different data structures
    Map<String, dynamic> mindMapData;
    if (data.containsKey('mindMap')) {
      mindMapData = data['mindMap'] as Map<String, dynamic>;
    } else {
      mindMapData = data;
    }
    
    // Create root node
    final rootTitle = mindMapData['title'] as String? ?? 'Topic';
    final rootNode = Node.Id(rootTitle);
    nodeMap['root'] = rootNode;
    graph.addNode(rootNode);
    
    // Build graph from children
    final children = mindMapData['children'] as List?;
    if (children != null && children.isNotEmpty) {
      _addChildrenToGraph(graph, nodeMap, 'root', rootNode, children, 0);
    } else {
      // If no children, add a placeholder to show something
      final placeholderNode = Node.Id('Loading...');
      graph.addNode(placeholderNode);
      graph.addEdge(rootNode, placeholderNode);
    }
    
    return graph;
  }

  void _addChildrenToGraph(
    Graph graph,
    Map<String, Node> nodeMap,
    String parentId,
    Node parentNode,
    List children,
    int depth,
  ) {
    for (final child in children) {
      if (child is Map<String, dynamic>) {
        final childId = child['id'] as String? ?? 'node_${nodeMap.length}';
        final childTitle = child['title'] as String?;
        
        // Skip if title is null or empty
        if (childTitle == null || childTitle.isEmpty) {
          continue;
        }
        
        // Create child node
        final childNode = Node.Id(childTitle);
        nodeMap[childId] = childNode;
        graph.addNode(childNode);
        graph.addEdge(parentNode, childNode);
        
        // Recursively add grandchildren
        final grandchildren = child['children'] as List?;
        if (grandchildren != null && grandchildren.isNotEmpty) {
          _addChildrenToGraph(
            graph,
            nodeMap,
            childId,
            childNode,
            grandchildren,
            depth + 1,
          );
        }
      }
    }
  }

  Algorithm _getLayout(Map<String, dynamic>? layoutInfo) {
    final layoutStyle = layoutInfo?['layoutStyle'] as String? ?? 'hierarchical';
    final orientation = layoutInfo?['orientation'] as String? ?? 'top_to_bottom';
    
    switch (layoutStyle) {
      case 'radial':
      case 'force_directed':
        final config = FruchtermanReingoldConfiguration()
          ..shuffleNodes = false;
        return FruchtermanReingoldAlgorithm(
          config,
          renderer: ArrowEdgeRenderer(noArrow: true),
        );
      
      case 'buchheim_walker':
        final buchheimConfig = BuchheimWalkerConfiguration()
          ..orientation = orientation == 'left_to_right'
              ? BuchheimWalkerConfiguration.ORIENTATION_LEFT_RIGHT
              : BuchheimWalkerConfiguration.ORIENTATION_TOP_BOTTOM
          ..siblingSeparation = 120
          ..levelSeparation = 150
          ..subtreeSeparation = 120
          ..useCurvedConnections = true;
        return BuchheimWalkerAlgorithm(
          buchheimConfig,
          TreeEdgeRenderer(buchheimConfig),
        );
      
      case 'hierarchical':
      default:
        final sugiyamaConfig = SugiyamaConfiguration()
          ..orientation = orientation == 'left_to_right'
              ? SugiyamaConfiguration.ORIENTATION_LEFT_RIGHT
              : SugiyamaConfiguration.ORIENTATION_TOP_BOTTOM;
        return SugiyamaAlgorithm(sugiyamaConfig);
    }
  }

  Widget _buildNodeWidget(Node node) {
    // Get the actual title from the node key with null safety
    final nodeValue = node.key?.value;
    if (nodeValue == null) {
      return const SizedBox.shrink();
    }
    
    final rootTitle = mindMapData['title'] as String? ?? 'Topic';
    final label = nodeValue.toString();
    if (label.isEmpty) {
      return const SizedBox.shrink();
    }
    
    final isRoot = label == rootTitle;
    final keywords = _extractKeywords(label);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: isRoot
            ? LinearGradient(
                colors: [
                  SynaptiqTheme.primary,
                  SynaptiqTheme.primary.withValues(alpha: 0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : LinearGradient(
                colors: [
                  Colors.white,
                  Colors.grey.shade50,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRoot
              ? SynaptiqTheme.primary
              : SynaptiqTheme.cardBorder,
          width: isRoot ? 2.5 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isRoot
                ? SynaptiqTheme.primary.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.1),
            blurRadius: isRoot ? 8 : 4,
            offset: Offset(0, isRoot ? 4 : 2),
            spreadRadius: isRoot ? 1 : 0,
          ),
        ],
      ),
      child: _buildNodeContent(label, keywords, isRoot),
    );
  }

  List<String> _extractKeywords(String text) {
    // Extract important keywords (capitalized words, technical terms)
    final words = text.split(' ');
    final keywords = <String>[];
    
    for (final word in words) {
      final cleanWord = word.trim().replaceAll(RegExp(r'[^\w]'), '');
      if (cleanWord.length > 3) {
        // Check if it's a keyword (capitalized, or common study terms)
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
      'momentum', 'force', 'energy', 'velocity', 'acceleration',
      'reaction', 'solution', 'compound', 'element', 'molecule',
    ];
    return studyKeywords.contains(word.toLowerCase());
  }

  Widget _buildNodeContent(String label, List<String> keywords, bool isRoot) {
    if (keywords.isEmpty || label.length < 15) {
      // Simple text for short labels
      return Text(
        label,
        style: TextStyle(
          color: isRoot ? Colors.white : SynaptiqTheme.primary,
          fontSize: isRoot ? 15 : 13,
          fontWeight: isRoot ? FontWeight.bold : FontWeight.w700,
          letterSpacing: 0.3,
        ),
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }
    
    // Rich text with highlighted keywords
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
          fontSize: isRoot ? 15 : 13,
          fontWeight: isKeyword 
              ? FontWeight.bold 
              : (isRoot ? FontWeight.w600 : FontWeight.w500),
          letterSpacing: 0.3,
          backgroundColor: isKeyword && !isRoot
              ? SynaptiqTheme.primary.withValues(alpha: 0.15)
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
}
