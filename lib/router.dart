import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/motion.dart';
import 'providers/admin_provider.dart';
import 'ui/admin/admin_placeholder_page.dart';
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

  final router = GoRouter(
    initialLocation: initialUser != null
        ? (adminCache.loaded && adminCache.isAdmin
            ? '/admin/overview'
            : '/home')
        : '/auth',
    refreshListenable: combinedRefresh,
    redirect: (context, state) {
      if (Firebase.apps.isEmpty) return null;

      final loggedIn = FirebaseAuth.instance.currentUser != null;
      final location = state.matchedLocation;
      final onAuthPage = location == '/auth';
      final onAdminRoute = location.startsWith('/admin');

      if (!loggedIn) {
        return onAuthPage ? null : '/auth';
      }

      if (onAuthPage) {
        if (!adminCache.loaded) return null;
        return adminCache.isAdmin ? '/admin/overview' : '/home';
      }

      if (onAdminRoute && adminCache.loaded && !adminCache.isAdmin) {
        return '/home';
      }

      if (location == '/admin') {
        return '/admin/overview';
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
        pageBuilder: (context, state) => AppMotion.slideDetailPage(
          key: state.pageKey,
          child: const AdminPlaceholderPage(
            title: 'Laporan Finansial (Owner)',
            subtitle: 'Akses privat via ketuk logo 5x + password owner & auto-lock 5 menit.',
            showBackToKitchen: true,
          ),
        ),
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
              child: const AdminPlaceholderPage(
                title: 'Desember, Minggu 2',
                subtitle: 'Ringkasan operasional dapur, produksi box, dan antrean ACC Pay Later.',
              ),
            ),
          ),
          GoRoute(
            path: '/admin/orders',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const AdminPlaceholderPage(
                title: 'Pesanan & Pay Later',
                subtitle: 'Daftar pesanan siswa, verifikasi ACC Pay Later, dan status pelunasan.',
              ),
            ),
          ),
          GoRoute(
            path: '/admin/attendance',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const AdminPlaceholderPage(
                title: 'Absensi pengambilan',
                subtitle: 'Checklist serah terima box harian dan rekap nampan per tingkat.',
              ),
            ),
          ),
          GoRoute(
            path: '/admin/menu',
            pageBuilder: (context, state) => AppMotion.fadeTabPage(
              key: state.pageKey,
              child: const AdminPlaceholderPage(
                title: 'Menu mingguan & template',
                subtitle: 'Pengaturan lauk utama Senin–Jumat dan bank template rolling.',
              ),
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
