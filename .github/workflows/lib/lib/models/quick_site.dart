import 'package:flutter/material.dart';

class QuickSite {
  final String name;
  final String url;
  final IconData icon;
  final Color color;

  const QuickSite({
    required this.name,
    required this.url,
    required this.icon,
    required this.color,
  });

  static const List<QuickSite> defaultSites = [
    QuickSite(
      name: 'Google',
      url: 'https://www.google.com',
      icon: Icons.search_rounded,
      color: Color(0xFF4285F4),
    ),
    QuickSite(
      name: 'YouTube',
      url: 'https://m.youtube.com',
      icon: Icons.play_arrow_rounded,
      color: Color(0xFFFF0000),
    ),
    QuickSite(
      name: 'GitHub',
      url: 'https://github.com',
      icon: Icons.code_rounded,
      color: Color(0xFF8B5CF6),
    ),
    QuickSite(
      name: 'Wikipedia',
      url: 'https://en.m.wikipedia.org',
      icon: Icons.menu_book_rounded,
      color: Color(0xFF00D4FF),
    ),
    QuickSite(
      name: 'Instagram',
      url: 'https://www.instagram.com',
      icon: Icons.camera_alt_rounded,
      color: Color(0xFFE1306C),
    ),
    QuickSite(
      name: 'News',
      url: 'https://news.google.com',
      icon: Icons.newspaper_rounded,
      color: Color(0xFF34A853),
    ),
  ];
}
