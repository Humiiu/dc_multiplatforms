import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/motion.dart';
import 'providers/admin_provider.dart';
import 'ui/admin/admin_attendance_page.dart';
import 'ui/admin/admin_menu_page.dart';
import 'ui/admin/admin_orders_page.dart';
import 'ui/admin/admin_overview_page.dart';
import 'ui/admin/admin_shell.dart';
import 'ui/auth_page.dart';
import 'ui/change_password_page.dart';
import 'ui/change_username_page.dart';
import 'ui/checkout_page.dart';
import 'ui/edit_profile_page.dart';
import 'ui/history_page.dart';
import 'ui/home_page.dart';
import 'ui/main_shell.dart';
import 'ui/order_page.dart';
import 'ui/owner/owner_finance_page.dart';
import 'ui/owner/owner_logs_page.dart';
import 'ui/owner/owner_settings_page.dart';
import 'ui/owner/owner_shell.dart';
import 'ui/owner/owner_users_page.dart';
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
  final authRefresh = _AuthRouterRefreshListenable();
  final adminCache = ref.read(adminRoleCacheProvider);
  final combinedRefresh = Listenable.merge([authRefresh, adminCache]);

  String homeForRole() {
    if (adminCache.isOwner) return '/owner/finance';
    if (adminCache.isAdmin) return '/admin/overview';
    return '/home';
  }

  final router = GoRouter(
    initialLocation: initialUser != null
        ? (adminCache.loaded ? homeForRole() : '/home')
        : '/auth',
    refreshListenable: combinedRefresh,
    redirect: (context, state) {
      if (Firebase.apps.isEmpty) return null;

      final loggedIn = FirebaseAuth.instance.currentUser != null;
      final location = state.matchedLocation;
      final onAuthPage = location == '/auth';
      final onAdminRoute = location.startsWith('/admin');
      final onOwnerRoute = location.startsWith('/owner');

      if (!loggedIn) {
        return onAuthPage ? null : '/auth';
      }

      if (onAuthPage) {
        if (!adminCache.loaded) return null;
        return homeForRole();
      }

      if (onOwnerRoute && adminCache.loaded && !adminCache.isOwner) {
        return adminCache.isAdmin ? '/admin/overview' : '/home';
      }

      if (onAdminRoute && adminCache.loaded && !adminCache.isAdmin) {
        return '/home';
      }

      if (location == '/admin') {
        return '/admin/overview';
      }

      if (location == '/owner') {
        return '/owner/finance';
      }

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
      GoRoute(
        path: '/admin/finance',
        redirect: (context, state) => '/owner/finance',
      ),
      ShellRoute(
        builder: (context, state, child) => OwnerShell(child: child),
        routes: [
          GoRoute(
            path: '/owner',
            redirect: (context, state) => '/owner/finance',
          ),
          GoRoute(
            path: '/owner/finance',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const OwnerFinancePage(),
            ),
          ),
          GoRoute(
            path: '/owner/users',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const OwnerUsersPage(),
            ),
          ),
          GoRoute(
            path: '/owner/logs',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const OwnerLogsPage(),
            ),
          ),
          GoRoute(
            path: '/owner/settings',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const OwnerSettingsPage(),
            ),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: '/admin',
            redirect: (context, state) => '/admin/overview',
          ),
          GoRoute(
            path: '/admin/overview',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const AdminOverviewPage(),
            ),
          ),
          GoRoute(
            path: '/admin/orders',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: AdminOrdersPage(
                initialFilter: state.uri.queryParameters['filter'],
              ),
            ),
          ),
          GoRoute(
            path: '/admin/attendance',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const AdminAttendancePage(),
            ),
          ),
          GoRoute(
            path: '/admin/menu',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const AdminMenuPage(),
            ),
          ),
        ],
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
    authRefresh.dispose();
    router.dispose();
  });

  return router;
});
