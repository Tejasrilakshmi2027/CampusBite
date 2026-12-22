
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers.dart';
import '../../../../core/theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  String? error;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    setState(() => error = null);

    try {
      final repository = ref.read(authRepositoryProvider);
      final hasToken = await repository.hasToken();

      if (!mounted) return;

      if (!hasToken) {
        context.go('/login');
        return;
      }

      await repository.getProfile();

      if (mounted) context.go('/home');
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Unable to verify your session. Check your connection.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 88,
                width: 88,
                decoration: BoxDecoration(
                  color: CampusTheme.orange,
                  borderRadius: BorderRadius.circular(27),
                ),
                child: const Icon(
                  Icons.restaurant_rounded,
                  color: Colors.white,
                  size: 45,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'CampusBite',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: CampusTheme.dark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Smarter meals. Better campus life.',
                style: TextStyle(color: CampusTheme.muted),
              ),
              const SizedBox(height: 35),
              if (error == null)
                const CircularProgressIndicator(
                  color: CampusTheme.orange,
                )
              else ...[
                Text(error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _restoreSession,
                  child: const Text('Try again'),
                ),
                TextButton(
                  onPressed: () async {
                    await ref.read(authRepositoryProvider).logout();
                    if (context.mounted) context.go('/login');
                  },
                  child: const Text('Go to login'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
