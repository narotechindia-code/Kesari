import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import '../core/utils/url_helper.dart';
import '../models/message_model.dart';

class MessageBubble extends StatefulWidget {
  final MessageModel message;
  final VoidCallback? onRegenerate;
  final Function(String text)? onEditPrompt;

  const MessageBubble({
    super.key,
    required this.message,
    this.onRegenerate,
    this.onEditPrompt,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble>
    with SingleTickerProviderStateMixin {
  bool _copied = false;
  late final AnimationController _revealCtrl;
  late final Animation<double> _revealAnim;

  bool get isUser => widget.message.sender == 'user';

  @override
  void initState() {
    super.initState();
    _revealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..forward();
    _revealAnim = CurvedAnimation(parent: _revealCtrl, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _revealCtrl.dispose();
    super.dispose();
  }

  void _copyMessage() {
    if (widget.message.content.isEmpty) return;
    Clipboard.setData(ClipboardData(text: widget.message.content));
    HapticFeedback.selectionClick();
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Widget _wrapBlurReveal(Widget child) {
    return AnimatedBuilder(
      animation: _revealAnim,
      builder: (_, __) {
        final t = _revealAnim.value;
        final sigma = (1.0 - t) * 5.5;
        final dy = (1.0 - t) * 14.0;
        final content = Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
        if (sigma < 0.15) return content;
        return ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: content,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final msg = widget.message;

    if (isUser) {
      return _wrapBlurReveal(Padding(
        padding: const EdgeInsets.fromLTRB(56, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (msg.attachments.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.end,
                children: msg.attachments.map((att) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor, width: 0.7),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          att.mimeType.startsWith('image')
                              ? Icons.image_outlined
                              : Icons.insert_drive_file_outlined,
                          size: 14,
                          color: theme.colorScheme.onSurface,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Text(
                            att.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
            ],
            if (msg.content.isNotEmpty)
              GestureDetector(
                onLongPress: _copyMessage,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: SelectableText(
                    msg.content,
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.42,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.onEditPrompt != null && msg.content.isNotEmpty)
                  _ActionIconButton(
                    icon: Icons.edit_outlined,
                    tooltip: 'Edit prompt',
                    onTap: () => widget.onEditPrompt!(msg.content),
                  ),
                _ActionIconButton(
                  icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                  tooltip: 'Copy',
                  onTap: _copyMessage,
                ),
              ],
            ),
          ],
        ),
      ));
    }

    // Assistant Message — clean borderless full-width prose
    return _wrapBlurReveal(Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (msg.content.isEmpty && msg.isStreaming)
            const SizedBox(height: 4)
          else
            MarkdownBody(
              data: msg.content,
              selectable: true,
              builders: {
                'pre': _CodeBlockBuilder(theme),
              },
              onTapLink: (text, href, title) {
                if (href != null) launchExternalUrl(context, href);
              },
              styleSheet: MarkdownStyleSheet(
                p: TextStyle(
                  fontSize: 15.5,
                  height: 1.55,
                  color: theme.colorScheme.onSurface,
                ),
                h1: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                  color: theme.colorScheme.onSurface,
                ),
                h2: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: theme.colorScheme.onSurface,
                ),
                h3: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: theme.colorScheme.onSurface,
                ),
                listBullet: TextStyle(
                  fontSize: 15.5,
                  color: theme.colorScheme.onSurface,
                ),
                strong: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
                blockquoteDecoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: theme.dividerColor, width: 3),
                  ),
                ),
                code: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 13,
                  color: theme.colorScheme.onSurface,
                  backgroundColor: theme.colorScheme.surfaceContainer,
                ),
                codeblockPadding: EdgeInsets.zero,
                codeblockDecoration: const BoxDecoration(),
                tableBorder: TableBorder.all(color: theme.dividerColor, width: 0.7),
                tableCellsPadding: const EdgeInsets.all(8),
                a: TextStyle(
                  color: theme.colorScheme.secondary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),

          // Source Citation Pills
          if (msg.citations.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: msg.citations.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final cit = entry.value;
                return InkWell(
                  onTap: () => launchExternalUrl(context, cit.link),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: theme.dividerColor, width: 0.6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$idx',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: theme.hintColor,
                          ),
                        ),
                        const SizedBox(width: 5),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Text(
                            cit.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          // Subtle Action Row (Copy, Regenerate)
          if (!msg.isStreaming && msg.content.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ActionIconButton(
                  icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                  tooltip: 'Copy response',
                  onTap: _copyMessage,
                ),
                if (widget.onRegenerate != null)
                  _ActionIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Regenerate',
                    onTap: widget.onRegenerate!,
                  ),
              ],
            ),
          ],
        ],
      ),
    ));
  }
}

class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 16, color: theme.hintColor),
        ),
      ),
    );
  }
}

/// Code block card with language header and Copy Code button.
class _CodeBlockBuilder extends MarkdownElementBuilder {
  final ThemeData theme;

  _CodeBlockBuilder(this.theme);

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final codeText = element.textContent;
    String lang = '';
    final children = element.children;
    if (children != null && children.isNotEmpty && children.first is md.Element) {
      final cls = (children.first as md.Element).attributes['class'] ?? '';
      if (cls.startsWith('language-')) {
        lang = cls.substring(9);
      }
    }

    return _CodeBlockView(
      code: codeText.trimRight(),
      language: lang.isEmpty ? 'code' : lang,
      isDark: theme.brightness == Brightness.dark,
    );
  }
}

class _CodeBlockView extends StatefulWidget {
  final String code;
  final String language;
  final bool isDark;

  const _CodeBlockView({
    required this.code,
    required this.language,
    required this.isDark,
  });

  @override
  State<_CodeBlockView> createState() => _CodeBlockViewState();
}

class _CodeBlockViewState extends State<_CodeBlockView> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isDark ? const Color(0xFF0A0A0A) : const Color(0xFFF6F6F6);
    final headerBg =
        widget.isDark ? const Color(0xFF212121) : const Color(0xFFEBEBEB);
    final border = widget.isDark ? const Color(0xFF2E2E2E) : const Color(0xFFE0E0E0);
    final fg = widget.isDark ? const Color(0xFFE8E8E8) : const Color(0xFF1A1A1A);
    final subtle = widget.isDark ? const Color(0xFF9B9B9B) : const Color(0xFF666666);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 0.7),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            color: headerBg,
            child: Row(
              children: [
                Text(
                  widget.language,
                  style: TextStyle(
                    fontSize: 12,
                    color: subtle,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: widget.code));
                    HapticFeedback.selectionClick();
                    setState(() => _copied = true);
                    Future.delayed(const Duration(seconds: 2), () {
                      if (mounted) setState(() => _copied = false);
                    });
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _copied ? Icons.check_rounded : Icons.copy_rounded,
                        size: 14,
                        color: subtle,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _copied ? 'Copied' : 'Copy code',
                        style: TextStyle(fontSize: 11.5, color: subtle),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(14),
            child: SelectableText(
              widget.code,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 12.5,
                height: 1.48,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
