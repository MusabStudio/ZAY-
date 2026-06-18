import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/db/isar_service.dart';
import 'core/env/env_config.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await IsarService.instance.init();
  await EnvConfig().load();

  if (EnvConfig().hasSupabase) {
    try {
      await Supabase.initialize(
        url: EnvConfig().supabaseUrl,
        publishableKey: EnvConfig().supabaseAnonKey,
      );
    } catch (_) {}
  }

  runApp(const ProviderScope(child: ZayApp()));
}

class ZayApp extends ConsumerWidget {
  const ZayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final theme = themeState.mode == AppThemeMode.system
        ? (WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark
            ? AppTheme.dark()
            : AppTheme.light())
        : (themeState.mode == AppThemeMode.dark ? AppTheme.dark() : AppTheme.light());

    return MaterialApp(
      title: 'Zay',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: const AppShell(),
    );
  }
}
