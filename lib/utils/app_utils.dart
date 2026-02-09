import 'package:flutter/material.dart';

import '../models/scanned_resource.dart';

/// Layout and formatting utilities.
class AppUtils {
  AppUtils._();

  /// Responsive value by width breakpoints: narrow (<360), medium (<600), wide.
  static double responsiveValue(
    double width, {
    required double narrow,
    required double medium,
    required double wide,
  }) {
    if (width < 360) return narrow;
    if (width < 600) return medium;
    return wide;
  }

  static const List<String> monthNamesShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String monthName(int month) => monthNamesShort[month - 1];

  /// Format session date: "Today" or "DD Mon YYYY".
  static String formatSessionDate(DateTime date) {
    final now = DateTime.now();
    final isToday = date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
    return isToday
        ? 'Today'
        : '${date.day.toString().padLeft(2, '0')} ${monthName(date.month)} ${date.year}';
  }

  /// Icon for a topic based on keywords (for learning sessions list).
  static IconData iconForTopic(String topic) {
    final lower = topic.toLowerCase();
    if (lower.contains('photo') || lower.contains('plant') || lower.contains('bio')) {
      return Icons.eco;
    }
    if (lower.contains('quantum') || lower.contains('physics') || lower.contains('math')) {
      return Icons.science;
    }
    return Icons.menu_book;
  }

  /// Icon for resource type.
  static IconData iconForResourceType(ResourceType type) {
    switch (type) {
      case ResourceType.pdf:
        return Icons.picture_as_pdf;
      case ResourceType.image:
        return Icons.image;
      case ResourceType.url:
        return Icons.link;
      case ResourceType.text:
        return Icons.text_fields;
    }
  }
}
