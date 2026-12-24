import 'package:flutter/material.dart';
import '../chat/chat_screen.dart';

/// HomeScreen delegates directly to the chat-first interface.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ChatScreen();
  }
}
