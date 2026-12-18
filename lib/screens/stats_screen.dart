import 'package:flutter/material.dart';
import '../widgets/beta_placeholder_view.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const BetaPlaceholderView(
      appBarTitle: 'Beneficios',
      icon: Icons.card_giftcard_rounded,
      headline: 'Próximamente',
      description:
          'Pronto descubrirás recompensas y beneficios exclusivos por apoyar proyectos.',
    );
  }
}
