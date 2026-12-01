import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/api_client.dart';
import 'data/session.dart';
import 'package:go_router/go_router.dart';
import 'models/models.dart';
import 'providers/providers.dart';
import 'screens/login_screen.dart';
import 'screens/parent/parent_shell.dart';
import 'screens/teacher/teacher_shell.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

final routerProvider = Provider<GoRouter>((ref) {
  late final GoRouter router;
  ApiClient.onUnauthorized = () {
    if (ref.read(currentUserProvider) == null) return; // already signed out (several requests can fail together)
    clearSession();
    ref.read(currentUserProvider.notifier).state = null;
    router.go('/login');
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Your session expired. Please sign in again.')));
  };
  router = GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final user = ref.read(currentUserProvider);
      final loggingIn = state.matchedLocation == '/login';
      if (user == null) return loggingIn ? null : '/login';
      if (loggingIn) return user.role == Role.parent ? '/parent' : '/teacher';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/parent', builder: (context, state) => const ParentShell()),
      GoRoute(path: '/teacher', builder: (context, state) => const TeacherShell()),
    ],
  );
  return router;
});
