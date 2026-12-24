import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/chat/chat_screen.dart';
import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  try {
    await container.read(firebaseServiceProvider).initialize();
  } catch (e) {
    debugPrint('Firebase init info: $e');
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const KesariApp(),
    ),
  );
}

class KesariApp extends ConsumerWidget {
  const KesariApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider).settings;
    final firebaseService = ref.watch(firebaseServiceProvider);
    final isSignedIn = firebaseService.isSignedIn;

    return MaterialApp(
      title: 'KESARI',
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      theme: AppTheme.lightTheme(settings.accentColor),
      darkTheme: AppTheme.darkTheme(settings.accentColor),
      home: isSignedIn ? const ChatScreen() : const LoginScreen(),
    );
  }
}
