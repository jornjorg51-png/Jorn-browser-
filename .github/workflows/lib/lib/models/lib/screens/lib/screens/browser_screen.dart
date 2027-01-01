import 'dart:async';
import 'dart:convert';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';
import 'home_screen.dart';

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  InAppWebViewController? _webViewController;
  final TextEditingController _urlController = TextEditingController();
  final FlutterTts _flutterTts = FlutterTts();

  bool _showHome = true;
  double _progress = 0;
  String? _detectedVideoUrl;

  double _currentVolume = 0.5;
  double _currentBrightness = 0.5;
  String? _gestureIndicator;

  // Live Dubbing State
  bool _isDubbingEnabled = false;
  String _targetLang = 'ta'; // 'ta' = Tamil, 'hi' = Hindi
  String _lastCaption = '';
  String _liveTranslatedText = '';
  Timer? _captionTimer;

  final List<String> _adDomains = [
    'doubleclick.net',
    'googlesyndication.com',
    'googleadservices.com',
    'adnxs.com',
    'popads.net',
  ];

  @override
  void initState() {
    super.initState();
    _initAudioAndControls();
  }

  Future<void> _initAudioAndControls() async {
    _currentVolume = await VolumeController().getVolume();
    try {
      _currentBrightness = await ScreenBrightness().current;
    } catch (_) {}

    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);

    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    session.becomingNoisyEventStream.listen((_) {
      _webViewController?.evaluateJavascript(
        source:
            "document.querySelectorAll('video, audio').forEach(e => e.pause());",
      );
      _flutterTts.stop();
    });
  }

  void _toggleDubbing(String langCode) {
    setState(() {
      if (_isDubbingEnabled && _targetLang == langCode) {
        _isDubbingEnabled = false;
        _liveTranslatedText = '';
        _captionTimer?.cancel();
        _flutterTts.stop();
        _setVideoVolume(1.0);
      } else {
        _isDubbingEnabled = true;
        _targetLang = langCode;
        _lastCaption = '';
        _flutterTts.setLanguage(langCode == 'ta' ? 'ta-IN' : 'hi-IN');
        _setVideoVolume(0.2); // Lower original video sound while dubbing
        _startCaptionPolling();
      }
    });
  }

  void _setVideoVolume(double vol) {
    _webViewController?.evaluateJavascript(
      source: "document.querySelectorAll('video').forEach(v => v.volume = $vol);",
    );
  }

  void _startCaptionPolling() {
    _captionTimer?.cancel();
    _captionTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) async {
      if (!_isDubbingEnabled || _webViewController == null) return;

      final result = await _webViewController?.evaluateJavascript(
        source: """
          (function() {
            var segs = document.querySelectorAll('.ytp-caption-segment, .caption-window');
            if (segs.length === 0) return '';
            return Array.from(segs).map(e => e.innerText).join(' ').trim();
          })();
        """,
      );

      final text = result?.toString().trim() ?? '';
      if (text.isNotEmpty && text != _lastCaption && text != 'null') {
        _lastCaption = text;
        final translated = await _translateText(text, _targetLang);
        if (translated.isNotEmpty && _isDubbingEnabled) {
          setState(() => _liveTranslatedText = translated);
          await _flutterTts.speak(translated);
        }
      }
    });
  }

  Future<String> _translateText(String text, String toLang) async {
    try {
      final url = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=$toLang&dt=t&q=${Uri.encodeComponent(text)}',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final buffer = StringBuffer();
        for (final item in data[0]) {
          buffer.write(item[0]);
        }
        return buffer.toString();
      }
    } catch (_) {}
    return '';
  }

  void _openUrl(String rawUrl) {
    String url = rawUrl.trim();
    if (url.isEmpty) return;

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      if (url.contains('.') && !url.contains(' ')) {
        url = 'https://$url';
      } else {
        url = 'https://www.google.com/search?q=${Uri.encodeComponent(url)}';
      }
    }

    setState(() {
      _showHome = false;
      _detectedVideoUrl = null;
      _urlController.text = url;
    });

    _webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(url)),
    );
  }
  Future<void> _handleBackNavigation() async {
    if (!_showHome && _webViewController != null) {
      final canGoBack = await _webViewController!.canGoBack();
      if (canGoBack) {
        await _webViewController!.goBack();
        return;
      }
      setState(() {
        _showHome = true;
        _detectedVideoUrl = null;
        _isDubbingEnabled = false;
        _captionTimer?.cancel();
        _flutterTts.stop();
        _urlController.clear();
      });
    }
  }

  void _handleVerticalDrag(DragUpdateDetails details, double screenWidth) {
    final delta = -details.delta.dy / 300;
    final isLeftSide = details.localPosition.dx < screenWidth / 2;

    if (isLeftSide) {
      _currentBrightness = (_currentBrightness + delta).clamp(0.0, 1.0);
      ScreenBrightness().setScreenBrightness(_currentBrightness);
      setState(() {
        _gestureIndicator =
            'Brightness: ${(_currentBrightness * 100).round()}%';
      });
    } else {
      _currentVolume = (_currentVolume + delta).clamp(0.0, 1.0);
      VolumeController().setVolume(_currentVolume, showSystemUI: false);
      setState(() {
        _gestureIndicator = 'Volume: ${(_currentVolume * 100).round()}%';
      });
    }
  }

  @override
  void dispose() {
    _captionTimer?.cancel();
    _flutterTts.stop();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return PopScope(
      canPop: _showHome,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBackNavigation();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              if (!_showHome)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  color: const Color(0xFF141830),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.home_rounded,
                            color: Color(0xFF00D4FF)),
                        onPressed: () {
                          setState(() {
                            _showHome = true;
                            _detectedVideoUrl = null;
                            _isDubbingEnabled = false;
                            _captionTimer?.cancel();
                            _flutterTts.stop();
                            _urlController.clear();
                          });
                        },
                      ),
                      Expanded(
                        child: TextField(
                          controller: _urlController,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                          textInputAction: TextInputAction.go,
                          onSubmitted: _openUrl,
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.08),
                            hintText: 'Enter URL or search',
                            hintStyle: const TextStyle(color: Colors.white54),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      // Live Dubbing Language Menu Button
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.translate_rounded,
                          color: _isDubbingEnabled
                              ? const Color(0xFF00D4FF)
                              : Colors.white70,
                        ),
                        tooltip: 'Live Voice Dubbing',
                        onSelected: _toggleDubbing,
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'ta',
                            child: Text(_isDubbingEnabled && _targetLang == 'ta'
                                ? 'Stop Tamil Dubbing'
                                : 'Live Tamil Dubbing (தமிழ்)'),
                          ),
                          PopupMenuItem(
                            value: 'hi',
                            child: Text(_isDubbingEnabled && _targetLang == 'hi'
                                ? 'Stop Hindi Dubbing'
                                : 'Live Hindi Dubbing (हिन्दी)'),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded,
                            color: Colors.white70),
                        onPressed: () => _webViewController?.reload(),
                      ),
                    ],
                  ),
                ),
              if (!_showHome && _progress < 1.0)
                LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: const Color(0xFF141830),
                  color: const Color(0xFF00D4FF),
                  minHeight: 2.5,
                ),
              Expanded(
                child: _showHome
                    ? HomeScreen(onOpenUrl: _openUrl)
                    : Stack(
                        children: [
                          GestureDetector(
                            onVerticalDragUpdate: (d) =>
                                _handleVerticalDrag(d, screenWidth),
                            onVerticalDragEnd: (_) {
                              setState(() => _gestureIndicator = null);
                            },
                            child: InAppWebView(
                              initialSettings: InAppWebViewSettings(
                                javaScriptEnabled: true,
                                mediaPlaybackRequiresUserGesture: false,
                                useShouldOverrideUrlLoading: true,
                              ),
                              onWebViewCreated: (controller) {
                                _webViewController = controller;
                              },
                              onProgressChanged: (controller, progress) {
                                setState(() => _progress = progress / 100);
                              },
                              onLoadStop: (controller, url) {
                                if (url != null) {
                                  _urlController.text = url.toString();
                                }
                              },
                              shouldOverrideUrlLoading:
                                  (controller, navigationAction) async {
                                final reqUrl = navigationAction.request.url
                                        ?.toString() ??
                                    '';
                                if (_adDomains.any((d) => reqUrl.contains(d))) {
                                  return NavigationActionPolicy.CANCEL;
                                }
                                return NavigationActionPolicy.ALLOW;
                              },
                              onLoadResource: (controller, resource) {
                                final resUrl = resource.url.toString();
                                if (resUrl.contains('.mp4') ||
                                    resUrl.contains('.m3u8')) {
                                  if (_detectedVideoUrl != resUrl) {
                                    setState(() => _detectedVideoUrl = resUrl);
                                  }
                                }
                              },
                            ),
                          ),
                          // Live Translated Subtitle Overlay
                          if (_isDubbingEnabled &&
                              _liveTranslatedText.isNotEmpty)
                            Positioned(
                              bottom: 72,
                              left: 16,
                              right: 16,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.75),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _liveTranslatedText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          if (_gestureIndicator != null)
                            Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.72),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  _gestureIndicator!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
        floatingActionButton: _detectedVideoUrl != null && !_showHome
            ? FloatingActionButton.extended(
                backgroundColor: const Color(0xFF7B2FF7),
                icon: const Icon(Icons.download_rounded, color: Colors.white),
                label: const Text('Video Found',
                    style: TextStyle(color: Colors.white)),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Sniffed video: $_detectedVideoUrl'),
                    ),
                  );
                },
              )
            : null,
      ),
    );
  }
}
