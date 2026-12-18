import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

/// Manages predictive buffering and preloading for TikTok-style vertical feeds.
/// Keeps current video playing, preloads the next 2-3 videos in the background,
/// and cleans up distant controllers to maintain optimal memory and decoder limits.
class VideoPreloadManager extends ChangeNotifier {
  final Map<int, VideoPlayerController> _controllers = {};
  int _currentIndex = 0;
  List<String> _urls = [];
  bool _isDisposed = false;

  int get currentIndex => _currentIndex;

  VideoPlayerController? getController(int index) => _controllers[index];

  void initializeFeed(List<String> urls) {
    if (_isDisposed) return;
    _urls = urls;
    onPageChanged(0, urls);
  }

  void onPageChanged(int newIndex, List<String> urls) {
    if (_isDisposed) return;
    _urls = urls;
    _currentIndex = newIndex;

    // 1. Play active controller, pause all others
    _controllers.forEach((index, controller) {
      if (index == newIndex) {
        if (controller.value.isInitialized && !controller.value.isPlaying) {
          controller.play();
        }
      } else {
        if (controller.value.isInitialized && controller.value.isPlaying) {
          controller.pause();
        }
      }
    });

    // 2. Ensure current video controller exists & is initialized
    _getOrCreateController(newIndex, playWhenReady: true);

    // 3. Pre-load next 2-3 videos predictively (TikTok-style predictive buffering)
    const int preloadCount = 3;
    for (int offset = 1; offset <= preloadCount; offset++) {
      final targetIndex = newIndex + offset;
      if (targetIndex < _urls.length) {
        _getOrCreateController(targetIndex, playWhenReady: false);
      }
    }

    // Also keep previous video (newIndex - 1) ready for smooth reverse scroll
    if (newIndex > 0) {
      _getOrCreateController(newIndex - 1, playWhenReady: false);
    }

    // 4. Safely dispose controllers outside the active sliding window to prevent memory leaks
    final keysToRemove = <int>[];
    _controllers.forEach((index, controller) {
      if (index < newIndex - 1 || index > newIndex + preloadCount) {
        keysToRemove.add(index);
      }
    });

    for (final key in keysToRemove) {
      final controller = _controllers.remove(key);
      controller?.pause();
      controller?.dispose();
    }

    notifyListeners();
  }

  void pauseCurrent() {
    final controller = _controllers[_currentIndex];
    if (controller != null && controller.value.isInitialized) {
      controller.pause();
    }
  }

  void resumeCurrent() {
    final controller = _controllers[_currentIndex];
    if (controller != null && controller.value.isInitialized) {
      controller.play();
    }
  }

  void _getOrCreateController(int index, {required bool playWhenReady}) {
    if (index < 0 || index >= _urls.length) return;
    final url = _urls[index].trim();
    if (url.isEmpty) return;

    if (_controllers.containsKey(index)) {
      final existing = _controllers[index]!;
      if (playWhenReady &&
          existing.value.isInitialized &&
          !existing.value.isPlaying) {
        existing.play();
      }
      return;
    }

    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      _controllers[index] = controller;

      controller.initialize().then((_) {
        if (_isDisposed) {
          controller.dispose();
          return;
        }
        controller.setLooping(true);
        if (index == _currentIndex && playWhenReady) {
          controller.play();
        } else {
          controller.pause();
        }
        notifyListeners();
      }).catchError((error) {
        debugPrint('Error initializing video at index $index ($url): $error');
      });
    } catch (e) {
      debugPrint('Error creating controller for index $index: $e');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    for (final controller in _controllers.values) {
      controller.pause();
      controller.dispose();
    }
    _controllers.clear();
    super.dispose();
  }
}
