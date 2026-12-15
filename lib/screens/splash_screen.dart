import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';
import '../core/storage/token_storage.dart';
import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final token = await TokenStorage.readToken();

    if (token == null || token.isEmpty) {
      _goTo('/login');
      return;
    }

    try {
      await AuthService().getMe();
      _goTo('/home');
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await TokenStorage.deleteToken();
        _goTo('/login');
      } else {
        if (mounted) setState(() => _error = 'Cannot connect to server.');
      }
    }
  }

  void _goTo(String route) {
    if (mounted) context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  size: 46,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'CampusConnect',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Student Portal & Directory',
                style: TextStyle(color: AppTheme.mutedInk, fontSize: 14),
              ),
              const SizedBox(height: 40),
              if (_error == null)
                const CircularProgressIndicator()
              else ...[
                Text(_error!, style: const TextStyle(color: AppTheme.mutedInk)),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: () {
                    setState(() => _error = null);
                    _checkAuthStatus();
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
