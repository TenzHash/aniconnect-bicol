import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'providers.dart';
import 'services/push_service.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/login_screen.dart';
import 'screens/buyer/buyer_shell.dart';
import 'screens/producer/producer_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!AppConfig.isConfigured) {
    runApp(const ConfigErrorApp());
    return;
  }
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );
  await PushService.init();
  runApp(const ProviderScope(child: AniConnectApp()));
}

class AniConnectApp extends StatelessWidget {
  const AniConnectApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'AniConnect Bicol',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AuthGate(),
      );
}

/// Chooses the screen by session and role (role-based navigation).
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final signedIn = ref.watch(supabaseProvider).auth.currentSession != null;
    if (auth.isLoading && !signedIn) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!signedIn) return const LoginScreen();

    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(friendlyError(e), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                  onPressed: () => ref.invalidate(profileProvider),
                  child: const Text('Retry')),
              TextButton(
                  onPressed: () => ref.read(repoProvider).signOut(),
                  child: const Text('Sign out')),
            ]),
          ),
        ),
      ),
      data: (p) {
        if (p == null) return const LoginScreen();
        if (p.role == 'admin') return const AdminShell();
        return p.isProducer ? const ProducerShell() : const BuyerShell();
      },
    );
  }
}

/// Shown when the APK was built without SUPABASE_URL / SUPABASE_ANON_KEY.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'This build has no Supabase settings.\n\n'
                'Add the SUPABASE_URL and SUPABASE_ANON_KEY repository secrets on GitHub, '
                'build the APK again and reinstall it.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
}
