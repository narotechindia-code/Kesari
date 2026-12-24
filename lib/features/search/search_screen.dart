import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/chat_model.dart';
import '../../providers/chat_provider.dart';
import '../chat/chat_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allChats = ref.watch(chatNotifierProvider).chats;

    final filteredChats = _query.isEmpty
        ? allChats
        : allChats.where((chat) {
            final q = _query.toLowerCase();
            return chat.title.toLowerCase().contains(q) ||
                chat.lastMessage.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(24),
            ),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search chats…',
                prefixIcon: Icon(Icons.search_rounded, size: 19, color: theme.hintColor),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (val) => setState(() => _query = val.trim()),
            ),
          ),
        ),
      ),
      body: filteredChats.isEmpty
          ? Center(
              child: Text(
                _query.isEmpty
                    ? 'No conversations yet'
                    : 'No chats match "$_query"',
                style: TextStyle(color: theme.hintColor, fontSize: 14.5),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: filteredChats.length,
              separatorBuilder: (_, __) => const Divider(indent: 62),
              itemBuilder: (context, index) {
                final ChatModel chat = filteredChats[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.surfaceContainer,
                    child: Icon(
                      chat.isPinned
                          ? Icons.push_pin_outlined
                          : Icons.chat_bubble_outline_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  title: Text(
                    chat.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
                  ),
                  subtitle: chat.lastMessage.isNotEmpty
                      ? Text(
                          chat.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: theme.hintColor),
                        )
                      : null,
                  onTap: () {
                    ref.read(chatNotifierProvider.notifier).selectChat(chat);
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const ChatScreen()),
                      (route) => false,
                    );
                  },
                );
              },
            ),
    );
  }
}
