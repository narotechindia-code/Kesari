import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/url_helper.dart';

void showKesariAboutDialog(BuildContext context) {
  final theme = Theme.of(context);

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              AppConstants.logoPath,
              width: 38,
              height: 38,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.bolt_rounded, color: theme.colorScheme.onSurface, size: 32),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(AppConstants.appName),
              Text(
                'Version ${AppConstants.appVersion}',
                style: TextStyle(fontSize: 12, color: theme.hintColor, fontWeight: FontWeight.normal),
              ),
            ],
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KESARI is an Indian AI assistant supporting 22 official languages, document & image understanding, live web search, and real-time Indian news RSS feeds.',
          ),
          const SizedBox(height: 16),
          Text(
            'Developed by ${AppConstants.developerName}',
            style: TextStyle(fontSize: 12.5, color: theme.hintColor),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => launchExternalUrl(ctx, AppConstants.developerWebsite),
            child: Text(
              AppConstants.developerWebsite,
              style: TextStyle(
                fontSize: 13.5,
                color: theme.colorScheme.onSurface,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
