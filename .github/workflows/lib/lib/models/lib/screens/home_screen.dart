import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/quick_site.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<String> onOpenUrl;

  const HomeScreen({
    super.key,
    required this.onOpenUrl,
  });

  @override
  Widget build(BuildContext context) {
    final searchController = TextEditingController();

    void handleSubmit(String input) {
      final trimmed = input.trim();
      if (trimmed.isEmpty) return;

      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        onOpenUrl(trimmed);
      } else if (trimmed.contains('.') && !trimmed.contains(' ')) {
        onOpenUrl('https://$trimmed');
      } else {
        final query = Uri.encodeComponent(trimmed);
        onOpenUrl('https://www.google.com/search?q=$query');
      }
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0A0E21),
            Color(0xFF1A103C),
            Color(0xFF091E3A),
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(flex: 1),
              const Text(
                'John Browser',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Cosmic Liquid Glass • Live Dubbing',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.65),
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 28),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.18),
                      ),
                    ),
                    child: TextField(
                      controller: searchController,
                      style: const TextStyle(color: Colors.white),
                      textInputAction: TextInputAction.search,
                      onSubmitted: handleSubmit,
                      decoration: InputDecoration(
                        hintText: 'Search or enter website URL',
                        hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.55),
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF00D4FF),
                        ),
                        suffixIcon: IconButton(
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Color(0xFF7B2FF7),
                          ),
                          onPressed: () => handleSubmit(searchController.text),
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Expanded(
                flex: 3,
                child: GridView.builder(
                  itemCount: QuickSite.defaultSites.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.95,
                  ),
                  itemBuilder: (context, index) {
                    final site = QuickSite.defaultSites[index];
                    return GestureDetector(
                      onTap: () => onOpenUrl(site.url),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.07),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.14),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: site.color.withOpacity(0.22),
                                  child: Icon(site.icon, color: site.color),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  site.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
