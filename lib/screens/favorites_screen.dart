import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/startup_project.dart';
import '../providers/favorites_provider.dart';
import '../providers/firebase_provider.dart';
import '../utils/project_actions.dart';
import 'main_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  static const _badgeGradients = [
    [Color(0xFF6C63FF), Color(0xFF3F8CFF)],
    [Color(0xFF7C4DFF), Color(0xFFE040FB)],
    [Color(0xFF00BFA5), Color(0xFF2979FF)],
    [Color(0xFFFF6D00), Color(0xFFFF4081)],
  ];

  List<Color> _gradientForName(String name) {
    if (name.isEmpty) return _badgeGradients[0];
    final idx = name.codeUnitAt(0) % _badgeGradients.length;
    return _badgeGradients[idx];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsyncValue = ref.watch(apiProjectsProvider);
    final favoriteIds = ref.watch(favoritesProvider);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scaffoldBgColor =
        isDark ? const Color(0xFF0D0C14) : const Color(0xFFF6F7FB);
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.white60 : Colors.black54;

    return Scaffold(
      backgroundColor: scaffoldBgColor,
      appBar: AppBar(
        title: Text(
          'Mis Favoritos',
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (projectsAsyncValue.hasValue)
            Builder(
              builder: (context) {
                final count = projectsAsyncValue.value!
                    .where((p) => favoriteIds.contains(p.id))
                    .length;
                if (count == 0) return const SizedBox.shrink();
                return Center(
                  child: Container(
                    margin: const EdgeInsets.only(right: 16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.deepPurpleAccent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.deepPurpleAccent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      '$count ${count == 1 ? 'proyecto' : 'proyectos'}',
                      style: TextStyle(
                        color: isDark
                            ? Colors.deepPurpleAccent.shade100
                            : Colors.deepPurple,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: projectsAsyncValue.when(
        data: (projects) {
          final favoriteProjects = projects
              .where((p) => favoriteIds.contains(p.id))
              .toList();

          if (favoriteProjects.isEmpty) {
            return _FavoritesEmptyState(
              titleColor: titleColor,
              subtitleColor: subtitleColor,
              isDark: isDark,
              onExplore: () {
                ref.read(selectedTabProvider.notifier).changeTab(2);
              },
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: favoriteProjects.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final project = favoriteProjects[index];
              return _FavoriteProjectCard(
                project: project,
                gradientColors: _gradientForName(project.name),
                isDark: isDark,
                onRemoveFavorite: () {
                  ref
                      .read(favoritesProvider.notifier)
                      .toggleFavorite(project.id);
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${project.name} eliminado de favoritos'),
                      duration: const Duration(seconds: 3),
                      action: SnackBarAction(
                        label: 'Deshacer',
                        onPressed: () {
                          ref
                              .read(favoritesProvider.notifier)
                              .toggleFavorite(project.id);
                        },
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text(
            'Error al cargar favoritos: $error',
            style: const TextStyle(color: Colors.redAccent),
          ),
        ),
      ),
    );
  }
}

class _FavoriteProjectCard extends StatelessWidget {
  final StartupProject project;
  final List<Color> gradientColors;
  final bool isDark;
  final VoidCallback onRemoveFavorite;

  const _FavoriteProjectCard({
    required this.project,
    required this.gradientColors,
    required this.isDark,
    required this.onRemoveFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark ? const Color(0xFF191726) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.07);
    final titleColor = isDark ? Colors.white : Colors.black87;
    final descriptionColor = isDark ? Colors.white70 : Colors.black54;
    final hasDeck = project.deckUrl.trim().isNotEmpty;
    final hasSurvey =
        project.surveyUrl != null && project.surveyUrl!.trim().isNotEmpty;
    final initial =
        project.name.isNotEmpty ? project.name[0].toUpperCase() : '?';

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Subtle top accent bar matching project monogram
          Container(
            height: 4,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              gradient: LinearGradient(colors: gradientColors),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          colors: gradientColors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 21,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            project.name,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (project.likesCount > 0)
                                _ProjectMetaChip(
                                  icon: Icons.lightbulb_outline,
                                  label: '${project.likesCount}',
                                  color: Colors.amber,
                                  isDark: isDark,
                                ),
                              if (hasDeck)
                                _ProjectMetaChip(
                                  icon: Icons.picture_as_pdf_outlined,
                                  label: 'Deck',
                                  color: Colors.deepPurpleAccent,
                                  isDark: isDark,
                                ),
                              if (hasSurvey)
                                _ProjectMetaChip(
                                  icon: Icons.assignment_outlined,
                                  label: 'Encuesta',
                                  color: Colors.blueAccent,
                                  isDark: isDark,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Quitar de favoritos',
                      icon: Icon(
                        Icons.bookmark_rounded,
                        color: isDark
                            ? Colors.deepPurpleAccent.shade100
                            : Colors.deepPurple,
                      ),
                      onPressed: onRemoveFavorite,
                    ),
                  ],
                ),
                if (project.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    project.description,
                    style: TextStyle(
                      color: descriptionColor,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            launchProjectDeck(context, project.deckUrl),
                        icon: const Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 17,
                        ),
                        label: const Text(
                          'Ver Deck',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? Colors.white
                              : Colors.deepPurple,
                          side: BorderSide(
                            color: (isDark
                                    ? Colors.white24
                                    : Colors.deepPurple.withValues(alpha: 0.35)),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () => launchProjectTicketsWhatsApp(
                          context,
                          project.ownerPhoneNumber,
                          project.name,
                        ),
                        icon: const Icon(
                          Icons.local_activity_outlined,
                          size: 18,
                        ),
                        label: const Text(
                          'Adquirir Tickets',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                    if (hasSurvey) ...[
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: 'Abrir encuesta',
                        onPressed: () =>
                            launchProjectSurvey(context, project.surveyUrl),
                        icon: const Icon(Icons.assignment_outlined, size: 19),
                        style: IconButton.styleFrom(
                          foregroundColor: Colors.blueAccent,
                          side: BorderSide(
                            color: Colors.blueAccent.withValues(alpha: 0.45),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.all(10),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  const _ProjectMetaChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: isDark ? Colors.white.withValues(alpha: 0.9) : color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoritesEmptyState extends StatelessWidget {
  final Color titleColor;
  final Color subtitleColor;
  final bool isDark;
  final VoidCallback onExplore;

  const _FavoritesEmptyState({
    required this.titleColor,
    required this.subtitleColor,
    required this.isDark,
    required this.onExplore,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.bookmark_border_rounded,
                size: 72,
                color: Colors.deepPurpleAccent,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No tienes favoritos guardados',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: titleColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Explora proyectos en el feed y guarda los que más te llamen la atención.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onExplore,
              icon: const Icon(Icons.explore_outlined, size: 18),
              label: const Text(
                'Explorar proyectos',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
