import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/languages.dart';
import '../../providers/chat_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/speech_provider.dart';
import '../../services/document_service.dart';
import '../../services/update_service.dart';
import '../../widgets/attachment_preview.dart';
import '../../widgets/cute_robot_widget.dart';
import '../../widgets/fluid_sidebar_scaffold.dart';
import '../../widgets/glass_modals.dart';
import '../../widgets/message_bubble.dart';
import '../../widgets/sidebar_drawer.dart';
import '../../widgets/typing_indicator.dart';
import '../../widgets/voice_overlay.dart';
import '../news/news_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final DocumentService _documentService = DocumentService();

  bool _hasText = false;
  bool _showScrollDown = false;

  @override
  void initState() {
    super.initState();
    _inputController.addListener(_onTextChanged);
    _scrollController.addListener(_onScrollChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateService.checkAndPrompt(context, silentIfUpToDate: true);
    });
  }

  void _onTextChanged() {
    final has = _inputController.text.trim().isNotEmpty;
    if (has != _hasText) setState(() => _hasText = has);
  }

  void _onScrollChanged() {
    if (!_scrollController.hasClients) return;
    final distanceFromBottom =
        _scrollController.position.maxScrollExtent - _scrollController.offset;
    final show = distanceFromBottom > 180;
    if (show != _showScrollDown) setState(() => _showScrollDown = show);
  }

  @override
  void dispose() {
    _inputController.removeListener(_onTextChanged);
    _scrollController.removeListener(_onScrollChanged);
    _inputController.dispose();
    _inputFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool force = false}) {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    final distance = max - _scrollController.offset;
    if (force || distance < 240) {
      _scrollController.animateTo(
        max,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final chatState = ref.watch(chatNotifierProvider);
    final chatNotifier = ref.read(chatNotifierProvider.notifier);
    final settings = ref.watch(settingsNotifierProvider.select((s) => s.settings));
    final strings = AppStrings(settings.language);
    final activeChat = chatState.activeChat;
    final messages = chatState.messages;
    final isGenerating = chatState.isGenerating;
    final webSearchEnabled = chatState.webSearchEnabled;
    final canSend = _hasText || chatState.currentAttachments.isNotEmpty;

    ref.listen<ChatState>(chatNotifierProvider, (previous, next) {
      final prevLen = previous?.messages.length ?? 0;
      if (next.messages.length > prevLen) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom(force: true));
      } else if (next.isGenerating) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    });

    return FluidSidebarScaffold(
      sidebar: const SidebarDrawer(),
      body: Builder(
        builder: (innerCtx) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Menu',
              onPressed: () {
                HapticFeedback.selectionClick();
                FluidSidebarScope.maybeOf(innerCtx)?.toggle();
              },
            ),
            title: InkWell(
              onTap: () => _showModelSheet(innerCtx, strings),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      activeChat?.isTemporary == true
                          ? strings.tr('temporary')
                          : 'KESARI',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      settings.thinkingMode,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: theme.hintColor,
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: theme.hintColor,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_square, size: 20),
                tooltip: strings.tr('newChat'),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  chatNotifier.createNewChat();
                },
              ),
              if (activeChat != null && messages.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded, size: 20),
                  tooltip: 'More',
                  onPressed: () => _showChatMenuSheet(innerCtx, chatNotifier, strings),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Messages or cute blinking robot landing screen
                Expanded(
                  child: Stack(
                    children: [
                      messages.isEmpty
                          ? _buildRobotLanding(theme, settings.accentColor, strings)
                          : ListView.builder(
                              controller: _scrollController,
                              physics: const BouncingScrollPhysics(
                                parent: AlwaysScrollableScrollPhysics(),
                              ),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.only(top: 8, bottom: 24),
                              itemCount: messages.length + (isGenerating ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index == messages.length) {
                                  final last = messages.isNotEmpty ? messages.last : null;
                                  if (last != null &&
                                      last.isStreaming &&
                                      last.content.isEmpty) {
                                    return TypingIndicator(
                                      thinkingMode: settings.thinkingMode,
                                    );
                                  }
                                  return const SizedBox.shrink();
                                }
                                final msg = messages[index];
                                return RepaintBoundary(
                                  child: MessageBubble(
                                    key: ValueKey(msg.id),
                                    message: msg,
                                    onRegenerate: msg.sender == 'ai'
                                        ? () => chatNotifier.regenerateResponse(msg.id)
                                        : null,
                                    onEditPrompt: msg.sender == 'user'
                                        ? (text) {
                                            _inputController.text = text;
                                            _inputController.selection =
                                                TextSelection.fromPosition(
                                              TextPosition(offset: text.length),
                                            );
                                            _inputFocusNode.requestFocus();
                                          }
                                        : null,
                                  ),
                                );
                              },
                            ),

                      // Blurred floating scroll-to-bottom pill
                      if (_showScrollDown && messages.isNotEmpty)
                        Positioned(
                          right: 16,
                          bottom: 12,
                          child: ClipOval(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Material(
                                color: theme.colorScheme.surfaceContainer
                                    .withValues(alpha: 0.85),
                                child: InkWell(
                                  onTap: () => _scrollToBottom(force: true),
                                  child: Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theme.dividerColor,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.arrow_downward_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Attachment preview chips
                AttachmentPreviewBar(
                  attachments: chatState.currentAttachments,
                  onRemove: chatNotifier.removeAttachment,
                ),

                // Active tool chips
                if (webSearchEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                    child: Row(
                      children: [
                        InputChip(
                          avatar: const Icon(Icons.language_rounded, size: 15),
                          label: Text(
                            strings.tr('webSearch'),
                            style: const TextStyle(fontSize: 12),
                          ),
                          onDeleted: () => chatNotifier.setWebSearch(false),
                          deleteIcon: const Icon(Icons.close_rounded, size: 14),
                          visualDensity: VisualDensity.compact,
                          shape: const StadiumBorder(),
                          backgroundColor: theme.colorScheme.surfaceContainer,
                          side: BorderSide(color: theme.dividerColor, width: 0.7),
                        ),
                      ],
                    ),
                  ),

                // Frosted realtime-blurred capsule composer bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? const Color(0xFF212124)
                                  : const Color(0xFFF3F3F5))
                              .withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: (isDark ? Colors.white : Colors.black)
                                .withValues(alpha: 0.08),
                            width: 0.9,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.add_rounded, size: 24),
                              tooltip: 'Tools',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _showPlusSheet(
                                innerCtx,
                                chatNotifier,
                                webSearchEnabled,
                                strings,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _inputController,
                                focusNode: _inputFocusNode,
                                minLines: 1,
                                maxLines: 5,
                                textCapitalization: TextCapitalization.sentences,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _handleSend(chatNotifier),
                                style: const TextStyle(fontSize: 14.5, height: 1.38),
                                decoration: InputDecoration(
                                  hintText: strings.tr('askAnything'),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 4,
                                  ),
                                ),
                              ),
                            ),
                            if (!isGenerating)
                              IconButton(
                                icon: Icon(
                                  Icons.mic_none_rounded,
                                  size: 21,
                                  color: theme.colorScheme.onSurface,
                                ),
                                tooltip: 'Voice dictation',
                                visualDensity: VisualDensity.compact,
                                onPressed: () async {
                                  FocusScope.of(innerCtx).unfocus();
                                  final dictated = await showCenteredMicModal(innerCtx);
                                  if (dictated != null && dictated.isNotEmpty) {
                                    final current = _inputController.text.trim();
                                    final combined =
                                        current.isEmpty ? dictated : '$current $dictated';
                                    _inputController.text = combined;
                                    _inputController.selection =
                                        TextSelection.fromPosition(
                                      TextPosition(offset: combined.length),
                                    );
                                  }
                                },
                              ),
                            const SizedBox(width: 2),
                            _ComposerActionButton(
                              isGenerating: isGenerating,
                              canSend: canSend,
                              onStop: () {
                                HapticFeedback.selectionClick();
                                chatNotifier.stopGeneration();
                              },
                              onSend: () => _handleSend(chatNotifier),
                              onVoice: () async {
                                FocusScope.of(innerCtx).unfocus();
                                final spoken = await showFullscreenVoiceMode(innerCtx);
                                if (spoken != null && spoken.isNotEmpty) {
                                  chatNotifier.sendMessage(spoken);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRobotLanding(ThemeData theme, Color accent, AppStrings strings) {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CuteRobotWidget(accentColor: accent, size: 190),
            const SizedBox(height: 14),
            Text(
              strings.tr('greeting'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              strings.tr('robotHint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: theme.hintColor,
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  void _handleSend(ChatNotifier notifier) {
    final text = _inputController.text.trim();
    if (text.isEmpty && ref.read(chatNotifierProvider).currentAttachments.isEmpty) {
      return;
    }
    HapticFeedback.lightImpact();
    // Smoothly close keyboard as message leaves with blur-to-reveal animation
    _inputFocusNode.unfocus();
    FocusScope.of(context).unfocus();
    _inputController.clear();
    ref.read(speechNotifierProvider.notifier).stop();
    notifier.sendMessage(text);
  }

  void _showChatMenuSheet(
    BuildContext context,
    ChatNotifier notifier,
    AppStrings strings,
  ) {
    final chat = ref.read(chatNotifierProvider).activeChat;
    if (chat == null) return;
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
                final title = await showGlassInputDialog(
                  context: context,
                  title: strings.tr('rename'),
                  initialValue: chat.title,
                  hintText: 'Enter chat title',
                  confirmLabel: strings.tr('save'),
                  cancelLabel: strings.tr('cancel'),
                );
                if (title != null) notifier.renameChat(chat, title);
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
                  message: 'This conversation will be permanently removed.',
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

  void _showPlusSheet(
    BuildContext context,
    ChatNotifier notifier,
    bool webSearchEnabled,
    AppStrings strings,
  ) {
    final theme = Theme.of(context);
    showGlassSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _QuickActionCard(
                  icon: Icons.camera_alt_outlined,
                  label: strings.tr('camera'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final att = await _documentService.pickImageFromCamera();
                    if (att != null) notifier.addAttachment(att);
                  },
                ),
                const SizedBox(width: 10),
                _QuickActionCard(
                  icon: Icons.photo_outlined,
                  label: strings.tr('photos'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final att = await _documentService.pickImageFromGallery();
                    if (att != null) notifier.addAttachment(att);
                  },
                ),
                const SizedBox(width: 10),
                _QuickActionCard(
                  icon: Icons.insert_drive_file_outlined,
                  label: strings.tr('files'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final att = await _documentService.pickDocument();
                    if (att != null) notifier.addAttachment(att);
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(),
            ListTile(
              leading: Icon(
                Icons.language_rounded,
                color: webSearchEnabled ? theme.colorScheme.secondary : null,
              ),
              title: Text(strings.tr('webSearch')),
              subtitle: const Text('Search live Indian web results'),
              trailing: Switch(
                value: webSearchEnabled,
                onChanged: (val) {
                  notifier.setWebSearch(val);
                  Navigator.pop(ctx);
                },
              ),
              onTap: () {
                notifier.toggleWebSearch();
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.newspaper_rounded),
              title: Text(strings.tr('indiaNews')),
              subtitle: const Text('Google News, The Hindu, TOI, NDTV & more'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NewsScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showModelSheet(BuildContext context, AppStrings strings) {
    final settings = ref.read(settingsNotifierProvider).settings;
    final notifier = ref.read(settingsNotifierProvider.notifier);

    showGlassSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                strings.tr('speed'),
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
            ),
            for (final mode in const [
              ('Fast', 'Instant, concise Sarvam replies', Icons.bolt_rounded),
              ('Medium', 'Balanced Sarvam reasoning', Icons.auto_awesome_rounded),
              ('High', 'Deep step-by-step Sarvam thinking', Icons.psychology_outlined),
            ])
              ListTile(
                leading: Icon(mode.$3),
                title: Text(mode.$1),
                subtitle: Text(mode.$2),
                trailing: settings.thinkingMode == mode.$1
                    ? Icon(Icons.check_rounded, color: settings.accentColor)
                    : null,
                onTap: () {
                  notifier.updateSettings(settings.copyWith(thinkingMode: mode.$1));
                  Navigator.pop(ctx);
                },
              ),
            const Divider(height: 16),
            ListTile(
              leading: const Icon(Icons.translate_rounded),
              title: Text(strings.tr('replyLang')),
              subtitle: Text(settings.language),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.pop(ctx);
                _showLanguageSheet(context, strings);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSheet(BuildContext context, AppStrings strings) {
    final settings = ref.read(settingsNotifierProvider).settings;
    final notifier = ref.read(settingsNotifierProvider.notifier);

    showGlassSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              strings.tr('language'),
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
            ),
          ),
          const Divider(),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              itemCount: AppLanguages.languages.length,
              itemBuilder: (_, index) {
                final lang = AppLanguages.languages[index];
                final selected = settings.language == lang.name;
                return ListTile(
                  title: Text(lang.name),
                  subtitle: Text(lang.nativeName),
                  trailing: selected
                      ? Icon(Icons.check_rounded, color: settings.accentColor)
                      : null,
                  onTap: () {
                    notifier.updateSettings(settings.copyWith(language: lang.name));
                    Navigator.pop(ctx);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ComposerActionButton extends StatelessWidget {
  final bool isGenerating;
  final bool canSend;
  final VoidCallback onStop;
  final VoidCallback onSend;
  final VoidCallback onVoice;

  const _ComposerActionButton({
    required this.isGenerating,
    required this.canSend,
    required this.onStop,
    required this.onSend,
    required this.onVoice,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final IconData icon;
    final VoidCallback onTap;
    final String tooltip;

    if (isGenerating) {
      icon = Icons.stop_rounded;
      onTap = onStop;
      tooltip = 'Stop generating';
    } else if (canSend) {
      icon = Icons.arrow_upward_rounded;
      onTap = onSend;
      tooltip = 'Send message';
    } else {
      icon = Icons.graphic_eq_rounded;
      onTap = onVoice;
      tooltip = 'Voice mode';
    }

    return Tooltip(
      message: tooltip,
      child: Material(
        color: theme.colorScheme.primary,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Icon(
                icon,
                key: ValueKey(icon),
                size: 20,
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: theme.colorScheme.onSurface),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
