import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/startup_project.dart';
import 'avi_assistant_sheet.dart';
import 'interaction_belt.dart';

class VideoPost extends StatefulWidget {
  final StartupProject project;
  final VideoPlayerController? controller;
  final bool isActive;

  const VideoPost({
    super.key,
    required this.project,
    this.controller,
    this.isActive = false,
  });

  @override
  State<VideoPost> createState() => _VideoPostState();
}

class _VideoPostState extends State<VideoPost> {
  bool _showPlayFeedback = false;

  void _onTapVideo() {
    final controller = widget.controller;
    if (controller != null && controller.value.isInitialized) {
      if (controller.value.isPlaying) {
        controller.pause();
      } else {
        controller.play();
      }
      setState(() {
        _showPlayFeedback = true;
      });
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          setState(() {
            _showPlayFeedback = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final isInitialized = controller != null && controller.value.isInitialized;

    return GestureDetector(
      onTap: _onTapVideo,
      child: Stack(
        children: [
          // Background Video Player
          Positioned.fill(
            child: isInitialized
                ? FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: controller.value.size.width,
                      height: controller.value.size.height,
                      child: VideoPlayer(controller),
                    ),
                  )
                : const Center(
                    child: CircularProgressIndicator(
                      color: Colors.deepPurpleAccent,
                    ),
                  ),
          ),

          // Play/Pause visual feedback on tap
          if (_showPlayFeedback && controller != null)
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  controller.value.isPlaying
                      ? Icons.play_arrow_rounded
                      : Icons.pause_rounded,
                  size: 54,
                  color: Colors.white,
                ),
              ),
            ),

          // Dark Gradient Overlay for text readability
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.7),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.4),
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Text Info (Name & Description)
          Positioned(
            bottom: 20,
            left: 16,
            right: 80, // Leave space for interaction belt
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.project.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.project.description,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // AVI Assistant badge (top right)
          Positioned(
            top: 12,
            right: 16,
            child: SafeArea(
              child: AviFloatingButton(project: widget.project),
            ),
          ),

          // Interaction Belt
          Positioned(
            bottom: 20,
            right: 8,
            child: InteractionBelt(project: widget.project),
          ),
        ],
      ),
    );
  }
}
