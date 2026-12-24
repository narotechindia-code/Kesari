import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../core/constants/app_constants.dart';
import '../core/utils/url_helper.dart';
import '../widgets/glass_modals.dart';

class AppUpdateInfo {
  final String version;
  final String releaseNotes;
  final String downloadUrl;
  final int sizeBytes;

  const AppUpdateInfo({
    required this.version,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.sizeBytes,
  });

  String get formattedSize {
    if (sizeBytes <= 0) return '';
    final mb = sizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

/// Dynamic GitHub Releases updater following the Naroupdater standard.
class UpdateService {
  static const String currentVersion = AppConstants.appVersion;
  static const String _latestApiUrl =
      'https://api.github.com/repos/${AppConstants.githubRepo}/releases/latest';

  /// Compares two semver strings (stripping leading `v`/`V`).
  /// Returns true when [latest] is strictly newer than [current].
  static bool isNewerVersion(String latest, String current) {
    final cleanLatest = latest.replaceFirst(RegExp(r'^[vV]'), '').trim();
    final cleanCurrent = current.replaceFirst(RegExp(r'^[vV]'), '').trim();

    final aParts = cleanLatest.split(RegExp(r'[.+\-]'));
    final bParts = cleanCurrent.split(RegExp(r'[.+\-]'));
    final len = aParts.length > bParts.length ? aParts.length : bParts.length;

    for (var i = 0; i < len; i++) {
      final a = i < aParts.length ? (int.tryParse(aParts[i]) ?? 0) : 0;
      final b = i < bParts.length ? (int.tryParse(bParts[i]) ?? 0) : 0;
      if (a != b) return a > b;
    }
    return false;
  }

  /// Queries GitHub Releases API for the latest published Android APK.
  static Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final response = await http
          .get(
            Uri.parse(_latestApiUrl),
            headers: const {
              'User-Agent': 'KESARI-Updater/1.0',
              'Accept': 'application/vnd.github+json',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] as String?) ?? '';
      if (tagName.isEmpty || !isNewerVersion(tagName, currentVersion)) {
        return null;
      }

      final assets = (data['assets'] as List<dynamic>?) ?? const [];
      Map<String, dynamic>? apkAsset;
      for (final raw in assets) {
        final asset = Map<String, dynamic>.from(raw as Map);
        final name = ((asset['name'] as String?) ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkAsset = asset;
          break;
        }
      }

      if (apkAsset == null) return null;
      final downloadUrl = (apkAsset['browser_download_url'] as String?) ?? '';
      if (downloadUrl.isEmpty) return null;

      return AppUpdateInfo(
        version: tagName.replaceFirst(RegExp(r'^[vV]'), ''),
        releaseNotes: ((data['body'] as String?) ?? '').trim(),
        downloadUrl: downloadUrl,
        sizeBytes: (apkAsset['size'] as int?) ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// Checks for updates and shows the custom frosted-glass prompt if available.
  static Future<void> checkAndPrompt(
    BuildContext context, {
    bool silentIfUpToDate = true,
  }) async {
    final info = await checkForUpdate();
    if (!context.mounted) return;

    if (info == null) {
      if (!silentIfUpToDate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You are on the latest version ($currentVersion).'),
          ),
        );
      }
      return;
    }

    final sizeText = info.formattedSize.isNotEmpty ? ' (${info.formattedSize})' : '';
    final shouldUpdate = await showGlassConfirmDialog(
      context: context,
      title: 'Update available: v${info.version}',
      message: 'A newer version of KESARI is ready to download$sizeText.',
      confirmLabel: 'Download',
      cancelLabel: 'Later',
      icon: Icons.system_update_rounded,
    );

    if (shouldUpdate && context.mounted) {
      await launchExternalUrl(context, info.downloadUrl);
    }
  }
}
