import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../providers/settings_provider.dart';

class ZenHeader extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback onOpenDrawer;
  final VoidCallback? onSearchTap;

  const ZenHeader({
    super.key,
    required this.title,
    required this.onOpenDrawer,
    this.onSearchTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsState = ref.watch(settingsNotifierProvider);
    final isZenMode = settingsState.isZenMode;
    final themeMode = settingsState.settings.themeMode;

    if (isZenMode) {
      return AppBar(
        toolbarHeight: 32,
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.self_improvement, size: 20),
            tooltip: 'Exit Zen Mode',
            onPressed: () {
              ref.read(settingsNotifierProvider.notifier).toggleZenMode();
            },
          ),
        ],
      );
    }

    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded),
        onPressed: onOpenDrawer,
      ),
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              AppConstants.logoPath,
              width: 28,
              height: 28,
              errorBuilder: (_, __, ___) => const Icon(Icons.bolt, color: Colors.orange),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
      actions: [
        if (onSearchTap != null)
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search Chats',
            onPressed: onSearchTap,
          ),
        IconButton(
          icon: Icon(
            themeMode == ThemeMode.dark
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded,
          ),
          tooltip: 'Toggle Theme',
          onPressed: () {
            final nextMode = themeMode == ThemeMode.dark
                ? ThemeMode.light
                : ThemeMode.dark;
            ref.read(settingsNotifierProvider.notifier).updateSettings(
                  settingsState.settings.copyWith(themeMode: nextMode),
                );
          },
        ),
        IconButton(
          icon: const Icon(Icons.self_improvement_rounded),
          tooltip: 'Zen Mode',
          onPressed: () {
            ref.read(settingsNotifierProvider.notifier).toggleZenMode();
          },
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
