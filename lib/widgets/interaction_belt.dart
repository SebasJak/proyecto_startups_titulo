import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../models/startup_project.dart';
import '../providers/favorites_provider.dart';
import '../providers/firebase_provider.dart';
import '../providers/likes_provider.dart';
import '../utils/project_actions.dart';

class InteractionBelt extends ConsumerStatefulWidget {
  final StartupProject project;

  const InteractionBelt({super.key, required this.project});

  @override
  ConsumerState<InteractionBelt> createState() => _InteractionBeltState();
}

class _InteractionBeltState extends ConsumerState<InteractionBelt> {
  void _onGuardarTap(BuildContext context) {
    ref.read(favoritesProvider.notifier).toggleFavorite(widget.project.id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Favoritos actualizados'),
        duration: Duration(milliseconds: 500),
      ),
    );
  }

  void _onLikeTap() {
    final likes = ref.read(likesProvider);
    final isCurrentlyLiked = likes.contains(widget.project.id);

    if (isCurrentlyLiked) {
      ref.read(likesProvider.notifier).removeLike(widget.project.id);
      decrementLikeCount(widget.project.id);
    } else {
      ref.read(likesProvider.notifier).addLike(widget.project.id);
      incrementLikeCount(widget.project.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final favorites = ref.watch(favoritesProvider);
    final isFavorite = favorites.contains(widget.project.id);

    final likes = ref.watch(likesProvider);
    final isLiked = likes.contains(widget.project.id);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (widget.project.surveyUrl != null &&
            widget.project.surveyUrl!.trim().isNotEmpty)
          _buildIcon(
            Icons.assignment,
            'Encuesta',
            () => launchProjectSurvey(context, widget.project.surveyUrl),
          ),
        _buildIcon(
          isFavorite ? Icons.bookmark : Icons.bookmark_border,
          'Guardar',
          () => _onGuardarTap(context),
        ),
        _buildIcon(
          isLiked ? Icons.lightbulb : Icons.lightbulb_outline,
          'Buena idea',
          _onLikeTap,
        ),
        _buildIcon(Icons.share, 'Recomendar', () {
          SharePlus.instance.share(
            ShareParams(
              text:
                  '¡Mira esta increíble idea de startup: ${widget.project.name}! \n\n${widget.project.description}',
            ),
          );
        }),
        _buildIcon(
          Icons.picture_as_pdf_outlined,
          'Ver Deck',
          () => launchProjectDeck(context, widget.project.deckUrl),
        ),
        _buildIcon(
          Icons.local_activity_outlined,
          'Adquirir\nTickets',
          () => launchProjectTicketsWhatsApp(
            context,
            widget.project.ownerPhoneNumber,
            widget.project.name,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildIcon(IconData icon, String label, VoidCallback onTap) {
    const textShadow = Shadow(
      color: Colors.black54,
      blurRadius: 6,
      offset: Offset(0, 1),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        children: [
          IconButton(
            icon: Icon(
              icon,
              size: 34,
              color: Colors.white,
              shadows: const [textShadow],
            ),
            onPressed: onTap,
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              height: 1.15,
              shadows: [textShadow],
            ),
          ),
        ],
      ),
    );
  }
}
