import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import 'user_provider.dart';

/// Cache sinkron role admin (dipakai oleh redirect di router).
/// Dibuat stabil (1 instance) dan disinkronkan via `ref.listen`.
class AdminRoleCache extends ChangeNotifier {
  bool _isAdmin = false;
  bool _loaded = false;

  bool get isAdmin => _isAdmin;
  bool get loaded => _loaded;

  void set(bool value) {
    if (_isAdmin == value && _loaded) return;
    _isAdmin = value;
    _loaded = true;
    notifyListeners();
  }

  void reset() {
    if (!_loaded && !_isAdmin) return;
    _isAdmin = false;
    _loaded = false;
    notifyListeners();
  }
}

final adminRoleCacheProvider = Provider<AdminRoleCache>((ref) {
  final cache = AdminRoleCache();

  ref.listen<AsyncValue<dynamic>>(
    authStateProvider,
    (_, next) {
      if (next.asData?.value == null) {
        cache.reset();
      }
    },
    fireImmediately: true,
  );

  ref.listen<AsyncValue<AppUser?>>(
    currentUserProfileProvider,
    (_, next) {
      final authUser = ref.read(authStateProvider).asData?.value;
      if (authUser == null) {
        cache.reset();
        return;
      }
      next.when(
        data: (u) => cache.set(u?.role == UserRole.admin),
        loading: () {},
        error: (e, _) => cache.set(false),
      );
    },
    fireImmediately: true,
  );

  ref.onDispose(cache.dispose);
  return cache;
});

/// Role user yang sedang login (user/admin). default `user` jika belum termuat.
final currentUserRoleProvider = Provider<UserRole>((ref) {
  final profile = ref.watch(currentUserProfileProvider);
  return profile.asData?.value?.role ?? UserRole.user;
});

/// Apakah user yang login bertindak sebagai admin (reaktif).
final isAdminProvider = Provider<bool>((ref) {
  return ref.watch(currentUserRoleProvider) == UserRole.admin;
});

/// Semua order antar user (khusus admin).
final adminOrdersProvider = FutureProvider<List<Order>>((ref) async {
  return ref.read(databaseServiceProvider).getAllOrders();
});

/// Semua user terdaftar (khusus admin).
final adminUsersProvider = FutureProvider<List<AppUser>>((ref) async {
  return ref.read(databaseServiceProvider).getAllUsers();
});

/// Menu mingguan (dipakai juga di halaman admin).
final adminMenuProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.read(databaseServiceProvider).getWeeklyMenu();
});
