import 'dart:io';
import 'package:flutter/material.dart';
import '../models/message_model.dart';

class AttachmentPreviewBar extends StatelessWidget {
  final List<ChatAttachment> attachments;
  final Function(int index) onRemove;

  const AttachmentPreviewBar({
    super.key,
    required this.attachments,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);

    return SizedBox(
      height: 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
        itemCount: attachments.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final att = attachments[index];
          final isImage = att.mimeType.startsWith('image');
          final hasLocalFile = att.path != null && File(att.path!).existsSync();

          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (isImage && hasLocalFile)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    File(att.path!),
                    width: 58,
                    height: 58,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  height: 58,
                  constraints: const BoxConstraints(maxWidth: 168),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.dividerColor, width: 0.7),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isImage
                            ? Icons.image_outlined
                            : Icons.insert_drive_file_outlined,
                        size: 20,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              att.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              att.mimeType.split('/').last.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: theme.hintColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Positioned(
                top: -5,
                right: -5,
                child: GestureDetector(
                  onTap: () => onRemove(index),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.scaffoldBackgroundColor,
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 12,
                      color: theme.scaffoldBackgroundColor,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
