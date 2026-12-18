import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/beta_placeholder_view.dart';
import 'main_screen.dart';

class TagsScreen extends ConsumerWidget {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BetaPlaceholderView(
      appBarTitle: 'Tickets',
      icon: Icons.local_activity_rounded,
      headline: 'Aún no hay tickets',
      description:
          'Cuando adquieras tickets para respaldar una startup, podrás verlos y gestionarlos aquí.',
      actionLabel: 'Explorar proyectos',
      onActionPressed: () {
        ref.read(selectedTabProvider.notifier).changeTab(2);
      },
    );
  }
}
