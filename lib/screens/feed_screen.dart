import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/startup_project.dart';
import '../providers/firebase_provider.dart';
import '../services/video_preload_manager.dart';
import '../widgets/video_post.dart';
import 'main_screen.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  late final PageController _pageController;
  late final VideoPreloadManager _preloadManager;
  List<StartupProject>? _lastProjects;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _preloadManager = VideoPreloadManager();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _preloadManager.dispose();
    super.dispose();
  }

  void _syncProjects(List<StartupProject> projects) {
    if (_lastProjects != projects) {
      _lastProjects = projects;
      final urls = projects.map((p) => p.videoUrl).toList();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _preloadManager.initializeFeed(urls);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Pause video playback when navigating away from Home feed (tab index 2)
    final currentTab = ref.watch(selectedTabProvider);
    if (currentTab != 2) {
      _preloadManager.pauseCurrent();
    } else {
      _preloadManager.resumeCurrent();
    }

    final projectsAsync = ref.watch(apiProjectsProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: projectsAsync.when(
        data: (projects) {
          if (projects.isEmpty) {
            return const Center(
              child: Text(
                "No hay startups aún",
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            );
          }

          _syncProjects(projects);
          final urls = projects.map((p) => p.videoUrl).toList();

          return PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: projects.length,
            onPageChanged: (index) {
              _preloadManager.onPageChanged(index, urls);
            },
            itemBuilder: (context, index) {
              final project = projects[index];
              return ListenableBuilder(
                listenable: _preloadManager,
                builder: (context, child) {
                  return VideoPost(
                    project: project,
                    controller: _preloadManager.getController(index),
                    isActive: index == _preloadManager.currentIndex,
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
        ),
        error: (err, stack) => Center(
          child: Text(
            'Error al cargar startups: $err',
            style: const TextStyle(color: Colors.redAccent),
          ),
        ),
      ),
    );
  }
}
