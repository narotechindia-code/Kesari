import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Safely launches an external URL without crashing on malformed strings.
Future<bool> launchExternalUrl(BuildContext context, String rawUrl) async {
  final trimmed = rawUrl.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null || (!uri.hasScheme)) {
    _showError(context, 'Invalid link');
    return false;
  }

  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      _showError(context, 'Could not open link');
    }
    return ok;
  } catch (_) {
    if (context.mounted) {
      _showError(context, 'Could not open link');
    }
    return false;
  }
}

void _showError(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
  );
}
