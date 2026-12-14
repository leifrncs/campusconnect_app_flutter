// lib/app/router.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../main.dart' show navigatorKey;
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/register_screen.dart';
import '../screens/splash_screen.dart';
import '../features/students/presentation/screens/student_list_screen.dart';
import '../features/students/presentation/screens/student_form_screen.dart';
import '../features/students/presentation/screens/student_detail_screen.dart';
import '../features/students/presentation/providers/student_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/students',
        builder: (_, __) => const StudentListScreen(),
        routes: [
          GoRoute(
            path: 'create',
            builder: (_, __) => const StudentFormScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (ctx, state) {
              final id = int.parse(state.pathParameters['id']!);
              return StudentDetailScreen(studentId: id);
            },
            routes: [
              GoRoute(
                path: 'edit',
                builder: (ctx, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  final matches = ProviderScope.containerOf(ctx)
                      .read(studentListProvider)
                      .students
                      .where((s) => s.id == id);
                  final student = matches.isEmpty ? null : matches.first;
                  return StudentFormScreen(student: student);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
