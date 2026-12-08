import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/motion.dart';
import 'ui/auth_page.dart';
import 'ui/change_password_page.dart';
import 'ui/change_username_page.dart';
import 'ui/checkout_page.dart';
import 'ui/edit_profile_page.dart';
import 'ui/history_page.dart';
import 'ui/home_page.dart';
import 'ui/main_shell.dart';
import 'ui/order_page.dart';
import 'ui/profile_page.dart';

class _AuthRouterRefreshListenable extends ChangeNotifier {
  StreamSubscription<User?>? _subscription;

  _AuthRouterRefreshListenable() {
    if (Firebase.apps.isNotEmpty) {
      _subscription = FirebaseAuth.instance.authStateChanges().listen((_) {
        notifyListeners();
      });
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final hasFirebase = Firebase.apps.isNotEmpty;
  final initialUser = hasFirebase ? FirebaseAuth.instance.currentUser : null;
  final refreshListenable = _AuthRouterRefreshListenable();

  final router = GoRouter(
    initialLocation: initialUser != null ? '/home' : '/auth',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      if (Firebase.apps.isEmpty) return null;

      final loggedIn = FirebaseAuth.instance.currentUser != null;
      final onAuthPage = state.matchedLocation == '/auth';

      if (loggedIn && onAuthPage) return '/home';
      if (!loggedIn && !onAuthPage) return '/auth';
      return null;
    },
    routes: [
      GoRoute(
        path: '/auth',
        pageBuilder: (context, state) => AppMotion.authPage(
          key: state.pageKey,
          child: const AuthPage(),
        ),
      ),
      GoRoute(
        path: '/checkout',
        pageBuilder: (context, state) => AppMotion.slideDetailPage(
          key: state.pageKey,
          child: const CheckoutPage(),
        ),
      ),
      GoRoute(
        path: '/edit-profile',
        pageBuilder: (context, state) => AppMotion.slideDetailPage(
          key: state.pageKey,
          child: const EditProfilePage(),
        ),
      ),
      GoRoute(
        path: '/change-username',
        pageBuilder: (context, state) => AppMotion.slideDetailPage(
          key: state.pageKey,
          child: const ChangeUsernamePage(),
        ),
      ),
      GoRoute(
        path: '/change-password',
        pageBuilder: (context, state) => AppMotion.slideDetailPage(
          key: state.pageKey,
          child: const ChangePasswordPage(),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const HomePage(),
            ),
          ),
          GoRoute(
            path: '/order',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const OrderPage(),
            ),
          ),
          GoRoute(
            path: '/history',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const HistoryPage(),
            ),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const ProfilePage(),
            ),
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    refreshListenable.dispose();
    router.dispose();
  });

  return router;
});
