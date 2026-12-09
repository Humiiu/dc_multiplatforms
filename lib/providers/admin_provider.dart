import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/menu.dart';
import '../models/order.dart';
import '../models/owner_models.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../ui/admin/admin_metrics.dart';
import '../ui/owner/owner_metrics.dart';
import 'user_provider.dart';

/// Cache sinkron role user (`user` / `admin` / `owner`) yang dipakai redirect router.
/// Dibuat stabil (1 instance) dan disinkronkan via `ref.listen`.
class AdminRoleCache extends ChangeNotifier {
  UserRole _role = UserRole.user;
  bool _loaded = false;

  UserRole get role => _role;
  bool get isOwner => _role == UserRole.owner;
  bool get isAdmin => _role == UserRole.admin || _role == UserRole.owner;
  bool get loaded => _loaded;

  void setRole(UserRole value) {
    if (_role == value && _loaded) return;
    _role = value;
    _loaded = true;
    notifyListeners();
  }

  /// Backward compatibility helper.
  void set(bool isAdminValue) {
    setRole(isAdminValue ? UserRole.admin : UserRole.user);
  }

  void reset() {
    if (!_loaded && _role == UserRole.user) return;
    _role = UserRole.user;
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
        data: (u) => cache.setRole(u?.role ?? UserRole.user),
        loading: () {},
        error: (e, _) => cache.setRole(UserRole.user),
      );
    },
    fireImmediately: true,
  );

  ref.onDispose(cache.dispose);
  return cache;
});

/// Role user yang sedang login (`user` / `admin` / `owner`).
final currentUserRoleProvider = Provider<UserRole>((ref) {
  final profile = ref.watch(currentUserProfileProvider);
  return profile.asData?.value?.role ?? UserRole.user;
});

/// Apakah user yang login memiliki akses operasional dapur (`admin` atau `owner`).
final isAdminProvider = Provider<bool>((ref) {
  final role = ref.watch(currentUserRoleProvider);
  return role == UserRole.admin || role == UserRole.owner;
});

/// Apakah user yang login adalah Super Owner (`owner`).
final isOwnerProvider = Provider<bool>((ref) {
  return ref.watch(currentUserRoleProvider) == UserRole.owner;
});

/// Helper pencatatan Audit Log otomatis dari aksi admin maupun owner.
Future<void> recordAdminAuditLog(
  WidgetRef ref, {
  required String action,
  required String category,
  required String summary,
  String targetId = '',
}) async {
  if (Firebase.apps.isEmpty) return;
  final authUser = ref.read(authServiceProvider).currentUser;
  final profile = ref.read(currentUserProfileProvider).asData?.value;
  final actorName = (profile?.name.trim().isNotEmpty == true)
      ? profile!.name.trim()
      : (profile?.username.trim().isNotEmpty == true
          ? profile!.username.trim()
          : 'Staf');
  final entry = AuditLogEntry(
    id: '',
    action: action,
    category: category,
    actorUid: authUser?.uid ?? profile?.uid ?? '',
    actorName: actorName,
    actorRole: (profile?.role ?? UserRole.admin).label,
    summary: summary,
    targetId: targetId,
    createdAt: DateTime.now(),
  );
  await ref.read(databaseServiceProvider).appendAuditLog(entry);
}

/// Stream real-time semua order antar user (khusus admin & owner).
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

/// Stream real-time semua user terdaftar (khusus admin & owner).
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

// ==================== SUPER OWNER PROVIDERS ====================

/// Stream pengeluaran modal dapur (`/expenses`) — khusus Super Owner.
final ownerExpensesProvider = StreamProvider<List<KitchenExpense>>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const <KitchenExpense>[]);
  }
  final isOwner = ref.watch(isOwnerProvider);
  if (!isOwner) {
    return Stream.value(const <KitchenExpense>[]);
  }
  return ref.watch(databaseServiceProvider).watchExpenses();
});

/// Stream Audit Log aktivitas (`/audit_logs`) — khusus Super Owner.
final ownerAuditLogsProvider = StreamProvider<List<AuditLogEntry>>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const <AuditLogEntry>[]);
  }
  final isOwner = ref.watch(isOwnerProvider);
  if (!isOwner) {
    return Stream.value(const <AuditLogEntry>[]);
  }
  return ref.watch(databaseServiceProvider).watchAuditLogs();
});

/// Stream pengaturan bisnis Dian Catering (`/settings/business`).
final businessSettingsProvider = StreamProvider<BusinessSettings>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const BusinessSettings());
  }
  return ref.watch(databaseServiceProvider).watchBusinessSettings();
});

/// Stream konfigurasi kunci layar privasi Owner (`/settings/ownerAuth`) — khusus Super Owner.
final ownerLockConfigProvider = StreamProvider<OwnerLockConfig>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const OwnerLockConfig());
  }
  final isOwner = ref.watch(isOwnerProvider);
  if (!isOwner) {
    return Stream.value(const OwnerLockConfig());
  }
  return ref.watch(databaseServiceProvider).watchOwnerLockConfig();
});

/// Ringkasan finansial 4 minggu terakhir + akumulasi — khusus Super Owner.
final ownerFinanceSummaryProvider = Provider<OwnerFinanceSummary>((ref) {
  final orders = ref.watch(adminOrdersProvider).asData?.value ?? const <Order>[];
  final expenses =
      ref.watch(ownerExpensesProvider).asData?.value ?? const <KitchenExpense>[];
  return computeOwnerFinanceSummary(orders, expenses);
});
