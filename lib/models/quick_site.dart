class QuickSite {
  final String name;
  final String url;
  final String icon;
  const QuickSite({required this.name, required this.url, required this.icon});
}

const List<QuickSite> defaultSites = [
  QuickSite(name: 'YouTube', url: 'https://m.youtube.com', icon: '▶'),
  QuickSite(name: 'Google', url: 'https://www.google.com', icon: 'G'),
  QuickSite(name: 'GitHub', url: 'https://github.com', icon: '⌘'),
];
