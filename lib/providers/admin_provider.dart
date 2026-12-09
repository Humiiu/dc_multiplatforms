import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/menu.dart';
import '../models/order.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../ui/admin/admin_metrics.dart';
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

/// Role user yang sedang login (user/admin). Default `user` jika belum termuat.
final currentUserRoleProvider = Provider<UserRole>((ref) {
  final profile = ref.watch(currentUserProfileProvider);
  return profile.asData?.value?.role ?? UserRole.user;
});

/// Apakah user yang login bertindak sebagai admin (reaktif).
final isAdminProvider = Provider<bool>((ref) {
  return ref.watch(currentUserRoleProvider) == UserRole.admin;
});

/// Stream real-time semua order antar user (khusus admin).
final adminOrdersProvider = StreamProvider<List<Order>>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const <Order>[]);
  }
  final isAdmin = ref.watch(isAdminProvider);
  if (!isAdmin) {
    return Stream.value(const <Order>[]);
  }
  return ref.watch(databaseServiceProvider).watchAllOrders();
});

/// Stream real-time semua user terdaftar (khusus admin).
final adminUsersProvider = StreamProvider<List<AppUser>>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const <AppUser>[]);
  }
  final isAdmin = ref.watch(isAdminProvider);
  if (!isAdmin) {
    return Stream.value(const <AppUser>[]);
  }
  return ref.watch(databaseServiceProvider).watchAllUsers();
});

/// Daftar pengajuan Pay Later yang masih menunggu ACC admin.
final adminPendingOrdersProvider = Provider<List<Order>>((ref) {
  final orders = ref.watch(adminOrdersProvider).asData?.value ?? const <Order>[];
  return orders
      .where((o) => classifyOrderStatus(o) == AdminOrderStatus.pendingAcc)
      .toList();
});

/// Jumlah pengajuan Pay Later yang menunggu ACC (dipakai untuk badge sidebar).
final adminPendingCountProvider = Provider<int>((ref) {
  return ref.watch(adminPendingOrdersProvider).length;
});

/// Agregat metrik operasional untuk halaman Overview Admin.
final adminOverviewMetricsProvider = Provider<AdminOverviewMetrics>((ref) {
  final orders = ref.watch(adminOrdersProvider).asData?.value ?? const <Order>[];
  return computeAdminOverviewMetrics(orders);
});

/// Menu mingguan (dipakai juga di halaman admin).
final adminMenuProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  if (Firebase.apps.isEmpty) return const {};
  return ref.read(databaseServiceProvider).getWeeklyMenu();
});

/// Stream real-time absensi pengambilan minggu berjalan (`/attendance/{weekKey}`).
final adminAttendanceWeekProvider =
    StreamProvider<Map<String, Map<String, dynamic>>>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const {});
  }
  final isAdmin = ref.watch(isAdminProvider);
  if (!isAdmin) {
    return Stream.value(const {});
  }
  final key = weekStorageKey();
  return ref.watch(databaseServiceProvider).watchAttendanceForWeek(key);
});

/// Stream real-time bank template lauk (`/menu_templates`).
final adminMenuTemplatesProvider = StreamProvider<List<MenuTemplate>>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const <MenuTemplate>[]);
  }
  final isAdmin = ref.watch(isAdminProvider);
  if (!isAdmin) {
    return Stream.value(const <MenuTemplate>[]);
  }
  return ref.watch(databaseServiceProvider).watchMenuTemplates();
});
