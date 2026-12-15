import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_client.dart';
import '../features/students/domain/entities/student.dart';
import '../features/students/presentation/screens/student_detail_screen.dart';
import '../features/students/presentation/screens/student_form_screen.dart';
import '../features/students/presentation/screens/student_list_screen.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/register_screen.dart';
import '../screens/splash_screen.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Application router covering existing auth/portal routes and Module 15 Students CRUD.
final routerProvider = Provider<GoRouter>((ref) {
  late final GoRouter router;

  void redirectToLogin() {
    router.go('/login');
  }

  DioClient.onUnauthorized = redirectToLogin;
  AuthService.onUnauthorized = redirectToLogin;
  ApiService.onUnauthorized = redirectToLogin;

  router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const HomeScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/students',
        builder: (_, state) => StudentListScreen(
          autoFocusSearch: state.uri.queryParameters['focus'] == '1',
        ),
        routes: [
          GoRoute(
            path: 'create',
            builder: (_, _) => const StudentFormScreen(),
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
                  final extra = state.extra;
                  return StudentFormScreen(
                    student: extra is Student ? extra : null,
                    studentId: id,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );

  return router;
});
