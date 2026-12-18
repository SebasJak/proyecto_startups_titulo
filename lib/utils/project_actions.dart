import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a startup's pitch deck preferring a native app (e.g. Google Drive)
/// over the browser, falling back to an external browser if unavailable.
Future<void> launchProjectDeck(BuildContext context, String deckUrl) async {
  final trimmed = deckUrl.trim();
  if (trimmed.isEmpty) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este proyecto aún no tiene un Deck disponible'),
        ),
      );
    }
    return;
  }

  final url = Uri.tryParse(trimmed);
  if (url == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el Deck PDF')),
      );
    }
    return;
  }

  // Prefer non-browser native apps (such as Google Drive) when available.
  try {
    final launchedInApp = await launchUrl(
      url,
      mode: LaunchMode.externalNonBrowserApplication,
    );
    if (launchedInApp) return;
  } catch (_) {
    // Fall back to external browser below.
  }

  if (await canLaunchUrl(url)) {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } else if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo abrir el Deck PDF')),
    );
  }
}

/// Opens a startup's optional survey URL in an external browser.
Future<void> launchProjectSurvey(
  BuildContext context,
  String? surveyUrl,
) async {
  if (surveyUrl == null || surveyUrl.trim().isEmpty) return;
  final url = Uri.tryParse(surveyUrl.trim());
  if (url != null && await canLaunchUrl(url)) {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } else if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo abrir la encuesta')),
    );
  }
}

/// Opens WhatsApp with a pre-filled message to acquire tickets for a startup.
Future<void> launchProjectTicketsWhatsApp(
  BuildContext context,
  String phoneNumber,
  String projectName,
) async {
  final message = Uri.encodeComponent(
    'Hola, estoy interesado en adquirir tickets para el proyecto: $projectName',
  );
  final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
  final whatsappUrl = Uri.parse('whatsapp://send?phone=$cleanPhone&text=$message');
  final waMeDigits = cleanPhone.replaceAll('+', '');
  final fallbackUrl = Uri.parse('https://wa.me/$waMeDigits?text=$message');

  try {
    if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl);
    } else if (await canLaunchUrl(fallbackUrl)) {
      await launchUrl(fallbackUrl, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir WhatsApp')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir WhatsApp')),
      );
    }
  }
}
