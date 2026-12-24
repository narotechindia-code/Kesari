import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_strings.dart';
import '../features/about/about_dialog.dart';
import '../features/news/news_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/settings_screen.dart';
import '../models/chat_model.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/settings_provider.dart';
import 'fluid_sidebar_scaffold.dart';
import 'glass_modals.dart';

class SidebarDrawer extends ConsumerWidget {
  const SidebarDrawer({super.key});

  void _closeSidebar(BuildContext context) {
    final scope = FluidSidebarScope.maybeOf(context);
    if (scope != null) {
      scope.close();
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final chatState = ref.watch(chatNotifierProvider);
    final chatNotifier = ref.read(chatNotifierProvider.notifier);
    final user = ref.watch(firebaseServiceProvider).currentUser;
    final lang = ref.watch(settingsNotifierProvider.select((s) => s.settings.language));
    final strings = AppStrings(lang);

    final pinned = chatState.pinnedChats;
    final recent = chatState.recentChats;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final weekStart = todayStart.subtract(const Duration(days: 7));

    final today = recent.where((c) => !c.updatedAt.isBefore(todayStart)).toList();
    final yesterday = recent
        .where((c) =>
            c.updatedAt.isBefore(todayStart) && !c.updatedAt.isBefore(yesterdayStart))
        .toList();
    final prevWeek = recent
        .where((c) =>
            c.updatedAt.isBefore(yesterdayStart) && !c.updatedAt.isBefore(weekStart))
        .toList();
    final older = recent.where((c) => c.updatedAt.isBefore(weekStart)).toList();

    return Material(
      color: theme.drawerTheme.backgroundColor ?? theme.colorScheme.surfaceContainerLow,
      child: SafeArea(
        child: Column(
          children: [
            // Search Pill + New Chat Compose
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        _closeSidebar(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SearchScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.search_rounded, size: 18, color: theme.hintColor),
                            const SizedBox(width: 8),
                            Text(
                              strings.tr('search'),
                              style: TextStyle(fontSize: 13.5, color: theme.hintColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.edit_square, size: 20),
                    tooltip: strings.tr('newChat'),
                    onPressed: () {
                      _closeSidebar(context);
                      chatNotifier.createNewChat();
                    },
                  ),
                ],
              ),
            ),

            // Primary Navigation
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                children: [
                  _DrawerNavTile(
                    icon: Icons.add_comment_outlined,
                    label: strings.tr('newChat'),
                    onTap: () {
                      _closeSidebar(context);
                      chatNotifier.createNewChat();
                    },
                  ),
                  _DrawerNavTile(
                    icon: Icons.newspaper_rounded,
                    label: strings.tr('indiaNews'),
                    onTap: () {
                      _closeSidebar(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NewsScreen()),
                      );
                    },
                  ),
                  _DrawerNavTile(
                    icon: Icons.visibility_off_outlined,
                    label: strings.tr('tempChat'),
                    onTap: () {
                      _closeSidebar(context);
                      chatNotifier.createNewChat(isTemporary: true);
                    },
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Divider(),
            ),

            // Chronological Chat History
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                children: [
                  if (pinned.isNotEmpty) ...[
                    _SectionLabel(strings.tr('pinned')),
                    ...pinned.map((c) => _buildChatRow(context, ref, c, strings)),
                  ],
                  if (today.isNotEmpty) ...[
                    _SectionLabel(strings.tr('today')),
                    ...today.map((c) => _buildChatRow(context, ref, c, strings)),
                  ],
                  if (yesterday.isNotEmpty) ...[
                    _SectionLabel(strings.tr('yesterday')),
                    ...yesterday.map((c) => _buildChatRow(context, ref, c, strings)),
                  ],
                  if (prevWeek.isNotEmpty) ...[
                    _SectionLabel(strings.tr('prev7')),
                    ...prevWeek.map((c) => _buildChatRow(context, ref, c, strings)),
                  ],
                  if (older.isNotEmpty) ...[
                    _SectionLabel(strings.tr('older')),
                    ...older.map((c) => _buildChatRow(context, ref, c, strings)),
                  ],
                  if (pinned.isEmpty && recent.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
                      child: Text(
                        strings.tr('noChats'),
                        style: TextStyle(fontSize: 12.5, color: theme.hintColor),
                      ),
                    ),
                ],
              ),
            ),

            const Divider(),

            // Bottom User Profile Bar
            InkWell(
              onTap: () {
                _closeSidebar(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: theme.colorScheme.primary,
                      backgroundImage:
                          user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                      child: user?.photoURL == null
                          ? Text(
                              (user?.displayName?.isNotEmpty ?? false)
                                  ? user!.displayName![0].toUpperCase()
                                  : 'K',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onPrimary,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        user?.displayName ?? 'Guest User',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.info_outline_rounded, size: 19, color: theme.hintColor),
                      tooltip: strings.tr('about'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        _closeSidebar(context);
                        showKesariAboutDialog(context);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatRow(
    BuildContext context,
    WidgetRef ref,
    ChatModel chat,
    AppStrings strings,
  ) {
    final theme = Theme.of(context);
    final isSelected =
        ref.watch(chatNotifierProvider.select((s) => s.activeChat?.id)) == chat.id;
    final notifier = ref.read(chatNotifierProvider.notifier);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1),
      decoration: BoxDecoration(
        color: isSelected ? theme.colorScheme.surfaceContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          _closeSidebar(context);
          notifier.selectChat(chat);
        },
        onLongPress: () => _showChatActions(context, ref, chat, strings),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 4, 9),
          child: Row(
            children: [
              if (chat.isPinned || chat.isTemporary) ...[
                Icon(
                  chat.isTemporary
                      ? Icons.visibility_off_outlined
                      : Icons.push_pin_outlined,
                  size: 14,
                  color: theme.hintColor,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  chat.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.more_horiz_rounded, size: 18, color: theme.hintColor),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                onPressed: () => _showChatActions(context, ref, chat, strings),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChatActions(
    BuildContext context,
    WidgetRef ref,
    ChatModel chat,
    AppStrings strings,
  ) {
    final notifier = ref.read(chatNotifierProvider.notifier);
    showGlassSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(chat.isPinned ? Icons.push_pin_outlined : Icons.push_pin_rounded),
              title: Text(chat.isPinned ? 'Unpin' : 'Pin'),
              onTap: () {
                Navigator.pop(ctx);
                notifier.togglePin(chat);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(strings.tr('rename')),
              onTap: () async {
                Navigator.pop(ctx);
                final newTitle = await showGlassInputDialog(
                  context: context,
                  title: strings.tr('rename'),
                  initialValue: chat.title,
                  hintText: 'Enter chat title',
                  confirmLabel: strings.tr('save'),
                  cancelLabel: strings.tr('cancel'),
                );
                if (newTitle != null) notifier.renameChat(chat, newTitle);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Duplicate'),
              onTap: () {
                Navigator.pop(ctx);
                notifier.duplicateChat(chat);
              },
            ),
            ListTile(
              leading: Icon(chat.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined),
              title: Text(chat.isArchived ? 'Unarchive' : strings.tr('archive')),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await showGlassConfirmDialog(
                  context: context,
                  title: chat.isArchived ? 'Unarchive chat?' : 'Archive chat?',
                  message: chat.isArchived
                      ? 'This conversation will return to your main history.'
                      : 'This conversation will be moved to your archive.',
                  confirmLabel: chat.isArchived ? 'Unarchive' : strings.tr('archive'),
                  cancelLabel: strings.tr('cancel'),
                  icon: Icons.archive_outlined,
                );
                if (ok) notifier.toggleArchive(chat);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              title: Text(strings.tr('delete'), style: const TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await showGlassConfirmDialog(
                  context: context,
                  title: 'Delete chat?',
                  message: '"${chat.title}" will be permanently removed.',
                  confirmLabel: strings.tr('delete'),
                  cancelLabel: strings.tr('cancel'),
                  isDestructive: true,
                  icon: Icons.delete_outline_rounded,
                );
                if (ok) notifier.deleteChat(chat);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).hintColor,
        ),
      ),
    );
  }
}
