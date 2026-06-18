import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../habits/habits_page.dart';
import '../timer/timer_page.dart';
import '../daily_plan/daily_plan_page.dart';
import '../weekly_schedule/weekly_schedule_page.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/theme/theme_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('More'),
        actions: [
          if (auth.isLoggedIn)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out',
              onPressed: () => ref.read(authProvider.notifier).signOut(),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!auth.isLoggedIn)
                _buildSignInCard(context, ref, auth),
              const SizedBox(height: 24),
              Text('Features', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              _FeatureGrid(),
              const SizedBox(height: 24),
              Text('Settings', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              _buildSettingsList(context, ref),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSignInCard(BuildContext context, WidgetRef ref, AuthState auth) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(Icons.cloud_off, size: 40, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 8),
            Text('Not signed in', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text('Sign in to sync your data across devices', style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Sign In'),
              onPressed: () => _showAuthDialog(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  void _showAuthDialog(BuildContext context, WidgetRef ref) {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    bool isSignUp = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isSignUp ? 'Create Account' : 'Sign In'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: const InputDecoration(hintText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                decoration: const InputDecoration(hintText: 'Password'),
                obscureText: true,
              ),
              const SizedBox(height: 8),
              TextButton(
                child: Text(isSignUp ? 'Already have an account? Sign in' : 'Don\'t have an account? Sign up'),
                onPressed: () => setDialogState(() => isSignUp = !isSignUp),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (isSignUp) {
                  ref.read(authProvider.notifier).signUp(emailController.text, passwordController.text);
                } else {
                  ref.read(authProvider.notifier).signInWithEmail(emailController.text, passwordController.text);
                }
                Navigator.pop(ctx);
              },
              child: Text(isSignUp ? 'Sign Up' : 'Sign In'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsList(BuildContext context, WidgetRef ref) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.palette),
            title: const Text('Appearance'),
            subtitle: const Text('Light / Dark / System'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showThemeDialog(context, ref),
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(Icons.sync),
            title: const Text('Sync'),
            subtitle: Text('Last sync: ${timeago.format(DateTime.now().subtract(const Duration(hours: 2)))}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Export Data'),
            subtitle: const Text('Backup your notes and tasks'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  void _showThemeDialog(BuildContext context, WidgetRef ref) {
    final currentMode = ref.read(themeProvider).mode;
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Appearance'),
        children: AppThemeMode.values.map((mode) => SimpleDialogOption(
          onPressed: () { ref.read(themeProvider.notifier).setMode(mode); Navigator.pop(ctx); },
          child: Row(
            children: [
              Icon(
                mode == AppThemeMode.light ? Icons.light_mode : mode == AppThemeMode.dark ? Icons.dark_mode : Icons.settings_brightness,
                size: 20,
                color: mode == currentMode ? Theme.of(ctx).colorScheme.primary : null,
              ),
              const SizedBox(width: 12),
              Text(
                mode == AppThemeMode.light ? 'Light' : mode == AppThemeMode.dark ? 'Dark' : 'System',
                style: TextStyle(
                  fontWeight: mode == currentMode ? FontWeight.w600 : null,
                ),
              ),
              const Spacer(),
              if (mode == currentMode)
                Icon(Icons.check, size: 18, color: Theme.of(ctx).colorScheme.primary),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

class _FeatureGrid extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final features = [
      _FeatureItem('Daily Plan', Icons.wb_sunny, Colors.amber, const DailyPlanPage()),
      _FeatureItem('Schedule', Icons.calendar_month, Colors.blue, const WeeklySchedulePage()),
      _FeatureItem('Habits', Icons.local_fire_department, Colors.orange, const HabitsPage()),
      _FeatureItem('Timer', Icons.timer, Colors.green, const TimerPage()),
      _FeatureItem('Settings', Icons.settings, Colors.grey, const SizedBox.shrink()),
    ];

    return Row(
      children: features.map((f) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => f.page)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: f.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(f.icon, color: f.color, size: 28),
                    ),
                    const SizedBox(height: 8),
                    Text(f.title, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ),
      )).toList(),
    );
  }
}

class _FeatureItem {
  final String title;
  final IconData icon;
  final Color color;
  final Widget page;
  _FeatureItem(this.title, this.icon, this.color, this.page);
}
