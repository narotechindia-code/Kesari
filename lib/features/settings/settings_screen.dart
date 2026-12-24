import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/languages.dart';
import '../../core/utils/url_helper.dart';
import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/update_service.dart';
import '../../widgets/glass_modals.dart';
import '../auth/login_screen.dart';

/// Clean category-based Settings screen. Each category opens its own dedicated page.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsNotifierProvider.select((s) => s.settings));
    final strings = AppStrings(settings.language);
    final firebaseService = ref.watch(firebaseServiceProvider);
    final user = firebaseService.currentUser;

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(strings.tr('settings')),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Compact Profile Banner
          _SectionCard(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                leading: CircleAvatar(
                  radius: 22,
                  backgroundColor: theme.colorScheme.primary,
                  backgroundImage:
                      user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                  child: user?.photoURL == null
                      ? Text(
                          (user?.displayName?.isNotEmpty ?? false)
                              ? user!.displayName![0].toUpperCase()
                              : 'K',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      : null,
                ),
                title: Text(
                  user?.displayName ?? 'Guest User',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  user?.email ?? 'Tap to manage account & profile',
                  style: TextStyle(fontSize: 12.5, color: theme.hintColor),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountSettingsPage()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Category Navigation List
          _SectionCard(
            children: [
              _CategoryTile(
                icon: Icons.tune_rounded,
                title: 'General',
                subtitle: '${_themeLabel(settings.themeMode)} · ${settings.language} · ${settings.thinkingMode}',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GeneralSettingsPage()),
                ),
              ),
              const Divider(),
              _CategoryTile(
                icon: Icons.auto_awesome_outlined,
                title: 'Personalization',
                subtitle: settings.aiCharacter,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PersonalizationSettingsPage()),
                ),
              ),
              const Divider(),
              _CategoryTile(
                icon: Icons.shield_outlined,
                title: 'Data Controls',
                subtitle: 'History, archive & location',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DataControlsSettingsPage()),
                ),
              ),
              const Divider(),
              _CategoryTile(
                icon: Icons.info_outline_rounded,
                title: 'About',
                subtitle: '${AppConstants.appName} v${AppConstants.appVersion}',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutSettingsPage()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Sign out / Sign in button
          _SectionCard(
            children: [
              ListTile(
                leading: Icon(
                  user != null ? Icons.logout_rounded : Icons.login_rounded,
                  color: user != null ? Colors.red : theme.colorScheme.onSurface,
                ),
                title: Text(
                  user != null ? strings.tr('signOut') : strings.tr('signInGoogle'),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: user != null ? Colors.red : theme.colorScheme.onSurface,
                  ),
                ),
                onTap: () async {
                  if (user != null) {
                    final ok = await showGlassConfirmDialog(
                      context: context,
                      title: 'Sign out?',
                      message: 'You will return to the sign-in screen.',
                      confirmLabel: strings.tr('signOut'),
                      cancelLabel: strings.tr('cancel'),
                      isDestructive: true,
                      icon: Icons.logout_rounded,
                    );
                    if (!ok) return;
                    await firebaseService.signOut();
                  }
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System';
    }
  }
}

/// 1. Account & Profile Page
class AccountSettingsPage extends ConsumerStatefulWidget {
  const AccountSettingsPage({super.key});

  @override
  ConsumerState<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends ConsumerState<AccountSettingsPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _nicknameController;
  late final TextEditingController _ageController;
  late final TextEditingController _stateController;
  late final TextEditingController _countryController;
  late final TextEditingController _occupationController;
  late final TextEditingController _moreAboutMeController;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(settingsNotifierProvider).profile;
    _nameController = TextEditingController(text: profile.name);
    _usernameController = TextEditingController(text: profile.username);
    _nicknameController = TextEditingController(text: profile.nickname);
    _ageController = TextEditingController(text: profile.age);
    _stateController = TextEditingController(text: profile.state);
    _countryController = TextEditingController(text: profile.country);
    _occupationController = TextEditingController(text: profile.occupation);
    _moreAboutMeController = TextEditingController(text: profile.moreAboutMe);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _nicknameController.dispose();
    _ageController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _occupationController.dispose();
    _moreAboutMeController.dispose();
    super.dispose();
  }

  void _save() {
    final updated = UserProfile(
      name: _nameController.text.trim(),
      username: _usernameController.text.trim(),
      nickname: _nicknameController.text.trim(),
      age: _ageController.text.trim(),
      state: _stateController.text.trim(),
      country: _countryController.text.trim(),
      occupation: _occupationController.text.trim(),
      moreAboutMe: _moreAboutMeController.text.trim(),
    );
    ref.read(settingsNotifierProvider.notifier).updateProfile(updated);
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(firebaseServiceProvider).currentUser;

    return Scaffold(
      appBar: AppBar(centerTitle: false, title: const Text('Account & Profile')),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            if (user != null) ...[
              _SectionCard(
                children: [
                  ListTile(
                    title: const Text('Email'),
                    subtitle: Text(user.email ?? '—'),
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text('User ID'),
                    subtitle: Text(user.uid, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: user.uid));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('UID copied')),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            const _SectionLabel('Personal Details'),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nicknameController,
                    decoration: const InputDecoration(labelText: 'Nickname'),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 96,
                  child: TextField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Age'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _stateController,
                    decoration: const InputDecoration(labelText: 'State'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _countryController,
                    decoration: const InputDecoration(labelText: 'Country'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _occupationController,
              decoration: const InputDecoration(labelText: 'Occupation'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _moreAboutMeController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'More about me'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _save,
              child: const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 2. General Page (Appearance, Accent, Language, Speed)
class GeneralSettingsPage extends ConsumerWidget {
  const GeneralSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsNotifierProvider.select((s) => s.settings));
    final notifier = ref.read(settingsNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(centerTitle: false, title: const Text('General')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          const _SectionLabel('Appearance'),
          _SectionCard(
            children: [
              for (final entry in const [
                (ThemeMode.system, 'System default', Icons.brightness_auto_outlined),
                (ThemeMode.light, 'Light', Icons.light_mode_outlined),
                (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
              ]) ...[
                ListTile(
                  leading: Icon(entry.$3),
                  title: Text(entry.$2),
                  trailing: settings.themeMode == entry.$1
                      ? Icon(Icons.check_rounded, color: settings.accentColor)
                      : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    notifier.updateSettings(settings.copyWith(themeMode: entry.$1));
                  },
                ),
                if (entry.$1 != ThemeMode.dark) const Divider(),
              ],
            ],
          ),

          const SizedBox(height: 20),
          const _SectionLabel('Accent Color'),
          _SectionCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  children: const [
                    Color(0xFFFF9933),
                    Color(0xFF10A37F),
                    Color(0xFF1E88E5),
                    Color(0xFFE53935),
                    Color(0xFF8E24AA),
                  ].map((color) {
                    final selected = settings.accentColor.toARGB32() == color.toARGB32();
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        notifier.updateSettings(settings.copyWith(accentColor: color));
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: theme.colorScheme.onSurface, width: 3)
                              : null,
                        ),
                        child: selected
                            ? const Icon(Icons.check_rounded, size: 20, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          const _SectionLabel('Language & Speed'),
          _SectionCard(
            children: [
              ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: const Text('Primary Language'),
                subtitle: Text(settings.language),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LanguagePickerPage()),
                ),
              ),
              const Divider(),
              for (final mode in const [
                ('Fast', 'Instant, concise replies', Icons.bolt_rounded),
                ('Medium', 'Balanced clarity & depth', Icons.auto_awesome_rounded),
                ('High', 'Deep step-by-step reasoning', Icons.psychology_outlined),
              ]) ...[
                ListTile(
                  leading: Icon(mode.$3),
                  title: Text(mode.$1),
                  subtitle: Text(mode.$2),
                  trailing: settings.thinkingMode == mode.$1
                      ? Icon(Icons.check_rounded, color: settings.accentColor)
                      : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    notifier.updateSettings(settings.copyWith(thinkingMode: mode.$1));
                  },
                ),
                if (mode.$1 != 'High') const Divider(),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Dedicated searchable language selector page
class LanguagePickerPage extends ConsumerStatefulWidget {
  const LanguagePickerPage({super.key});

  @override
  ConsumerState<LanguagePickerPage> createState() => _LanguagePickerPageState();
}

class _LanguagePickerPageState extends ConsumerState<LanguagePickerPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsNotifierProvider.select((s) => s.settings));
    final notifier = ref.read(settingsNotifierProvider.notifier);

    final filtered = AppLanguages.languages.where((l) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return l.name.toLowerCase().contains(q) || l.nativeName.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(centerTitle: false, title: const Text('Primary Language')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search 22 Indian languages…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(indent: 16),
              itemBuilder: (_, idx) {
                final lang = filtered[idx];
                final selected = settings.language == lang.name;
                return ListTile(
                  title: Text(lang.name),
                  subtitle: Text(lang.nativeName),
                  trailing: selected
                      ? Icon(Icons.check_rounded, color: settings.accentColor)
                      : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    notifier.updateSettings(settings.copyWith(language: lang.name));
                    Navigator.pop(context);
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

/// 3. Personalization Page
class PersonalizationSettingsPage extends ConsumerStatefulWidget {
  const PersonalizationSettingsPage({super.key});

  @override
  ConsumerState<PersonalizationSettingsPage> createState() =>
      _PersonalizationSettingsPageState();
}

class _PersonalizationSettingsPageState
    extends ConsumerState<PersonalizationSettingsPage> {
  late final TextEditingController _personaController;

  @override
  void initState() {
    super.initState();
    _personaController = TextEditingController(
      text: ref.read(settingsNotifierProvider).settings.aiCharacter,
    );
  }

  @override
  void dispose() {
    _personaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsNotifierProvider.select((s) => s.settings));
    final notifier = ref.read(settingsNotifierProvider.notifier);

    const presets = [
      'Helpful Assistant',
      'Concise & Direct',
      'News Analyst',
      'Friendly Tutor',
      'Code Architect',
    ];

    return Scaffold(
      appBar: AppBar(centerTitle: false, title: const Text('Personalization')),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _SectionCard(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.emoji_emotions_outlined),
                  title: const Text('Allow emojis in replies'),
                  subtitle: const Text('Toggle expressive emojis in answers'),
                  value: settings.emojiUsage,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    notifier.updateSettings(settings.copyWith(emojiUsage: val));
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionLabel('AI Persona Presets'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: presets.map((p) {
                final selected = settings.aiCharacter == p;
                return ChoiceChip(
                  label: Text(p),
                  selected: selected,
                  showCheckmark: false,
                  shape: const StadiumBorder(),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    _personaController.text = p;
                    notifier.updateSettings(settings.copyWith(aiCharacter: p));
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            const _SectionLabel('Custom Persona'),
            TextField(
              controller: _personaController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Describe how KESARI should respond…',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final text = _personaController.text.trim();
                if (text.isNotEmpty) {
                  notifier.updateSettings(settings.copyWith(aiCharacter: text));
                  HapticFeedback.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Persona saved')),
                  );
                }
              },
              child: const Text('Save persona'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 4. Data Controls Page
class DataControlsSettingsPage extends ConsumerWidget {
  const DataControlsSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider.select((s) => s.settings));
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final chatNotifier = ref.read(chatNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(centerTitle: false, title: const Text('Data Controls')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _SectionCard(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.location_on_outlined),
                title: const Text('Location context'),
                subtitle: const Text('Helps localize Indian queries'),
                value: settings.locationEnabled,
                onChanged: (val) {
                  HapticFeedback.selectionClick();
                  notifier.updateSettings(settings.copyWith(locationEnabled: val));
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionLabel('Conversation Storage'),
          _SectionCard(
            children: [
              ListTile(
                leading: const Icon(Icons.archive_outlined),
                title: const Text('Archive all chats'),
                onTap: () async {
                  final ok = await showGlassConfirmDialog(
                    context: context,
                    title: 'Archive all chats?',
                    message: 'All active conversations will be moved to your archive.',
                    confirmLabel: 'Archive all',
                    icon: Icons.archive_outlined,
                  );
                  if (!ok) return;
                  await chatNotifier.archiveAllChats();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('All chats archived')),
                    );
                  }
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                title: const Text('Delete all chats', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  final ok = await showGlassConfirmDialog(
                    context: context,
                    title: 'Delete all chats?',
                    message:
                        'All conversation history will be removed permanently. Your profile and settings will remain safe.',
                    confirmLabel: 'Delete all',
                    isDestructive: true,
                    icon: Icons.delete_outline_rounded,
                  );
                  if (!ok) return;
                  await chatNotifier.deleteAllChats();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('All chats deleted')),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 5. About Page
class AboutSettingsPage extends StatelessWidget {
  const AboutSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(centerTitle: false, title: const Text('About')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: theme.dividerColor, width: 0.8),
              ),
              clipBehavior: Clip.antiAlias,
              padding: const EdgeInsets.all(12),
              child: Image.asset(
                AppConstants.logoPath,
                errorBuilder: (_, __, ___) =>
                    Icon(Icons.bolt_rounded, size: 32, color: theme.colorScheme.onSurface),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text(
              AppConstants.appName,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          Center(
            child: Text(
              'Version ${AppConstants.appVersion}',
              style: TextStyle(fontSize: 12.5, color: theme.hintColor),
            ),
          ),
          const SizedBox(height: 24),
          _SectionCard(
            children: [
              const ListTile(
                title: Text('Developer'),
                subtitle: Text(AppConstants.developerName),
              ),
              const Divider(),
              ListTile(
                title: const Text('Website'),
                subtitle: const Text(AppConstants.developerWebsite),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => launchExternalUrl(context, AppConstants.developerWebsite),
              ),
              const Divider(),
              const ListTile(
                title: Text('News Sources'),
                subtitle: Text(
                  'Google News India, The Hindu, Times of India, NDTV, Indian Express, Livemint',
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.system_update_rounded),
                title: const Text('Check for updates'),
                subtitle: const Text('Current version ${AppConstants.appVersion}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => UpdateService.checkAndPrompt(
                  context,
                  silentIfUpToDate: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, size: 22),
      title: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12.5, color: theme.hintColor),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).hintColor,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final List<Widget> children;
  const _SectionCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor, width: 0.7),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}
