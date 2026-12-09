import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/menu.dart';
import '../models/owner_models.dart';
import '../models/user.dart';
import '../models/order.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) => DatabaseService());

class DatabaseService {
  static const Duration _readTimeout = Duration(seconds: 5);
  static const Duration _writeTimeout = Duration(seconds: 10);

  DatabaseReference get _root => FirebaseDatabase.instance.ref();

  // ---------- USER ----------
  Future<void> setUser(String uid, AppUser user) async {
    try {
      // Write user data + lookup indexes + initial debt node in one batch
      final updates = <String, dynamic>{
        'users/$uid': user.toMap(),
        'usernames/${user.username.trim().toLowerCase()}': {'uid': uid},
        'phones/${user.phone}': {'uid': uid},
        'debts/$uid': {
          'amount': 0,
          'limit': 100000,
          'lastUpdated': DateTime.now().millisecondsSinceEpoch,
        },
      };
      await _root.update(updates).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] setUser error: $e');
      rethrow;
    }
  }

  Future<AppUser?> getUser(String uid) async {
    try {
      final snap = await _root.child('users').child(uid).get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return null;
      return AppUser.fromMap(uid, snap.value as Map);
    } catch (e) {
      debugPrint('[DatabaseService] getUser error: $e');
      return null;
    }
  }

  /// Update specific user fields (e.g., photoUrl, name)
  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    try {
      await _root.child('users').child(uid).update(data).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] updateUser error: $e');
      rethrow;
    }
  }

  /// Ubah username siswa secara atomik (update node /users/`uid`, buat index /usernames/`new`, hapus index /usernames/`old`)
  Future<void> changeUsername(String uid, String oldUsername, String newUsername) async {
    final cleanOld = oldUsername.trim().toLowerCase();
    final cleanNew = newUsername.trim().toLowerCase();

    if (cleanNew.length < 3) {
      throw Exception('Username minimal 3 karakter.');
    }

    if (cleanNew == cleanOld) return;

    final taken = await isUsernameTaken(cleanNew);
    if (taken) {
      throw Exception('Username "$cleanNew" sudah digunakan. Pilih username lain.');
    }

    final updates = <String, dynamic>{
      'users/$uid/username': cleanNew,
      'usernames/$cleanNew': {'uid': uid},
      if (cleanOld.isNotEmpty) 'usernames/$cleanOld': null,
    };

    await _root.update(updates).timeout(_writeTimeout);
  }

  /// Update data profil siswa (nama, kelas, jurusan, nomor HP)
  Future<void> updateStudentProfile(
    String uid, {
    required String name,
    required String kelas,
    required String jurusan,
    String? phone,
  }) async {
    final updates = <String, dynamic>{
      'name': name.trim(),
      'kelas': kelas.trim(),
      'jurusan': jurusan.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
    };
    await _root.child('users').child(uid).update(updates).timeout(_writeTimeout);
  }

  /// Update / set photoUrl profil user
  Future<void> setProfilePhoto(String uid, String photoUrl) async {
    await _root.child('users').child(uid).update({'photoUrl': photoUrl}).timeout(_writeTimeout);
  }

  /// Hapus foto profil user dari database
  Future<void> removeProfilePhoto(String uid) async {
    await _root.child('users').child(uid).update({'photoUrl': null}).timeout(_writeTimeout);
  }

  /// Check if username is already taken (via lookup index)
  Future<bool> isUsernameTaken(String username) async {
    try {
      final snap = await _root.child('usernames').child(username.trim().toLowerCase()).get().timeout(_readTimeout);
      return snap.exists;
    } catch (e) {
      debugPrint('[DatabaseService] isUsernameTaken error: $e');
      return false;
    }
  }

  /// Check if phone is already registered (via lookup index)
  Future<bool> isPhoneRegistered(String phone) async {
    try {
      final snap = await _root.child('phones').child(phone).get().timeout(_readTimeout);
      return snap.exists;
    } catch (e) {
      debugPrint('[DatabaseService] isPhoneRegistered error: $e');
      return false;
    }
  }

  /// Look up user by username via /usernames lookup index
  Future<AppUser?> getUserByUsername(String username) async {
    try {
      final snap = await _root.child('usernames').child(username.trim().toLowerCase()).get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return null;
      final data = snap.value as Map;
      final uid = data['uid'] as String?;
      if (uid == null || uid.isEmpty) return null;
      return await getUser(uid);
    } catch (e) {
      debugPrint('[DatabaseService] getUserByUsername error: $e');
      return null;
    }
  }

  /// Get UID by phone from /phones lookup (no auth needed)
  Future<String?> getUidByPhone(String phone) async {
    try {
      final snap = await _root.child('phones').child(phone).get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return null;
      final data = snap.value as Map;
      final uid = data['uid'] as String?;
      if (uid == null || uid.isEmpty) return null;
      return uid;
    } catch (e) {
      debugPrint('[DatabaseService] getUidByPhone error: $e');
      return null;
    }
  }

  /// Look up user by phone number via /phones lookup index
  Future<AppUser?> getUserByPhone(String phone) async {
    try {
      final uid = await getUidByPhone(phone);
      if (uid == null) return null;
      return await getUser(uid);
    } catch (e) {
      debugPrint('[DatabaseService] getUserByPhone error: $e');
      return null;
    }
  }

  // ---------- MENU ----------
  // Structure: /menus/{day}/{menuId} where day is lowercase (senin, selasa, etc.)
  Future<Map<String, dynamic>> getWeeklyMenu() async {
    try {
      final snap = await _root.child('menus').get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return {};
      return (snap.value as Map).cast<String, dynamic>();
    } catch (e) {
      debugPrint('[DatabaseService] getWeeklyMenu error: $e');
      return {};
    }
  }

  /// Get menu for a specific day (key lowercase, e.g., 'senin')
  Future<Map<String, dynamic>> getMenusForDay(String day) async {
    try {
      final snap = await _root.child('menus').child(day.toLowerCase()).get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return {};
      return (snap.value as Map).cast<String, dynamic>();
    } catch (e) {
      debugPrint('[DatabaseService] getMenusForDay error: $e');
      return {};
    }
  }

  /// Add/update a menu item for a day
  Future<void> setMenuForDay(String day, String menuId, Map<String, dynamic> data) async {
    try {
      await _root.child('menus').child(day.toLowerCase()).child(menuId).set(data).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] setMenuForDay error: $e');
      rethrow;
    }
  }

  /// Stream real-time seluruh menu mingguan (`/menus`).
  Stream<Map<String, dynamic>> watchWeeklyMenu() async* {
    while (true) {
      try {
        await for (final event in _root.child('menus').onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            yield val.cast<String, dynamic>();
          } else {
            yield <String, dynamic>{};
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchWeeklyMenu stream notice: $e');
        yield await getWeeklyMenu();
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Simpan/ubah menu utama satu hari langsung di `/menus/{day}`.
  Future<void> setDayMenu(String dayKey, CateringDayMenu menu) async {
    try {
      await _root
          .child('menus')
          .child(dayKey.toLowerCase())
          .set(menu.toMap())
          .timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] setDayMenu error: $e');
      rethrow;
    }
  }

  /// Simpan seluruh jadwal 5 hari Senin–Jumat sekaligus dalam satu batch update.
  Future<void> setWeeklyMenusBatch(List<CateringDayMenu> menus) async {
    try {
      final updates = <String, dynamic>{};
      for (final menu in menus) {
        updates['menus/${menu.key.toLowerCase()}'] = menu.toMap();
      }
      await _root.update(updates).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] setWeeklyMenusBatch error: $e');
      rethrow;
    }
  }

  // ---------- ORDER ----------
  Future<String> createOrder(Order order) async {
    try {
      final newRef = order.id.isNotEmpty ? _root.child('orders').child(order.id) : _root.child('orders').push();
      final key = newRef.key ?? DateTime.now().millisecondsSinceEpoch.toString();
      final orderWithId = Order(
        id: key,
        userId: order.userId,
        userName: order.userName,
        userPhone: order.userPhone,
        userClass: order.userClass,
        userMajor: order.userMajor,
        week: order.week,
        date: order.date,
        days: order.days,
        amount: order.amount,
        payment: order.payment,
        isPaid: order.isPaid,
        status: order.status,
        createdAt: order.createdAt,
        dueDate: order.dueDate,
        paidAt: order.paidAt,
      );

      final updates = <String, dynamic>{
        'orders/$key': orderWithId.toMap(),
        if (order.userId.isNotEmpty) 'user_orders/${order.userId}/$key': true,
      };

      if (!order.isPaid && order.userId.isNotEmpty) {
        final currentDebt = await getUserDebt(order.userId);
        updates['debts/${order.userId}'] = {
          'amount': (currentDebt + order.amount).clamp(0, 100000),
          'limit': 100000,
          'lastUpdated': DateTime.now().millisecondsSinceEpoch,
        };
      }

      await _root.update(updates).timeout(_writeTimeout);
      return key;
    } catch (e) {
      debugPrint('[DatabaseService] createOrder error: $e');
      rethrow;
    }
  }

  Future<List<Order>> getUserOrders(String uid) async {
    try {
      final snap = await _root
          .child('orders')
          .orderByChild('userId')
          .equalTo(uid)
          .get()
          .timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return [];
      final Map<String, dynamic> map = (snap.value as Map).cast<String, dynamic>();
      final orders = map.entries
          .map((e) => Order.fromMap(e.key, e.value as Map))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (e) {
      // Graceful fallback — show empty state instead of crash
      debugPrint('[DatabaseService] getUserOrders error: $e');
      return [];
    }
  }

  /// Stream riwayat order siswa secara real-time dengan pengaman error handling & graceful fallback
  Stream<List<Order>> watchUserOrders(String uid) async* {
    if (uid.isEmpty) {
      yield <Order>[];
      return;
    }
    while (true) {
      try {
        await for (final event in _root.child('orders').orderByChild('userId').equalTo(uid).onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            final list = val.entries
                .map((e) => Order.fromMap(e.key.toString(), e.value as Map))
                .toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            yield list;
          } else {
            yield <Order>[];
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchUserOrders stream notice: $e');
        final fallback = await getUserOrders(uid);
        yield fallback;
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Get all active (unpaid) orders for a specific user - used for Tagihan Kamu
  Future<List<Order>> getActiveOrders(String uid) async {
    try {
      final snap = await _root
          .child('orders')
          .orderByChild('userId')
          .equalTo(uid)
          .get()
          .timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return [];
      final map = (snap.value as Map).cast<String, dynamic>();
      return map.entries
          .map((e) => Order.fromMap(e.key, e.value as Map))
          .where((o) => !o.isPaid)
          .toList();
    } catch (e) {
      debugPrint('[DatabaseService] getActiveOrders error: $e');
      return [];
    }
  }

  /// Mark order as paid (with debt recalculation)
  Future<void> markPaid(String orderId) async {
    try {
      final snap = await _root.child('orders').child(orderId).get().timeout(_readTimeout);
      if (snap.exists && snap.value != null) {
        final orderMap = snap.value as Map;
        final userId = orderMap['userId'] as String?;
        final amount = ((orderMap['amount'] ?? orderMap['totalPrice'] ?? 0) as num).toInt();
        final wasPaid = (orderMap['isPaid'] as bool?) ?? false;

        final updates = <String, dynamic>{
          'orders/$orderId/isPaid': true,
          'orders/$orderId/status': 'completed',
          'orders/$orderId/paidAt': DateTime.now().millisecondsSinceEpoch,
        };

        if (!wasPaid && userId != null && userId.isNotEmpty) {
          final currentDebt = await getUserDebt(userId);
          final newDebt = (currentDebt - amount).clamp(0, 100000);
          updates['debts/$userId'] = {
            'amount': newDebt,
            'limit': 100000,
            'lastUpdated': DateTime.now().millisecondsSinceEpoch,
          };
        }

        await _root.update(updates).timeout(_writeTimeout);
      } else {
        await _root.child('orders').child(orderId).update({
          'isPaid': true,
          'status': 'completed',
          'paidAt': DateTime.now().millisecondsSinceEpoch,
        }).timeout(_writeTimeout);
      }
    } catch (e) {
      debugPrint('[DatabaseService] markPaid error: $e');
      rethrow;
    }
  }

  // ---------- DEBTS ----------
  Future<int> getUserDebt(String uid) async {
    try {
      final snap = await _root.child('debts').child(uid).get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return 0;
      final data = snap.value as Map;
      return ((data['amount'] ?? 0) as num).toInt();
    } catch (e) {
      debugPrint('[DatabaseService] getUserDebt error: $e');
      return 0;
    }
  }

  Future<void> setUserDebt(String uid, int amount) async {
    try {
      await _root.child('debts').child(uid).set({
        'amount': amount.clamp(0, 100000),
        'limit': 100000,
        'lastUpdated': DateTime.now().millisecondsSinceEpoch,
      }).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] setUserDebt error: $e');
      rethrow;
    }
  }

  Future<void> payDebt(String uid, int paymentAmount) async {
    try {
      final current = await getUserDebt(uid);
      final newAmount = (current - paymentAmount).clamp(0, 100000);
      await setUserDebt(uid, newAmount);
    } catch (e) {
      debugPrint('[DatabaseService] payDebt error: $e');
      rethrow;
    }
  }

  /// Stream hutang pengguna secara real-time dengan pengaman error handling & graceful fallback
  Stream<int> watchUserDebt(String uid) async* {
    if (uid.isEmpty) {
      yield 0;
      return;
    }
    while (true) {
      try {
        await for (final event in _root.child('debts').child(uid).onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            yield ((val['amount'] ?? 0) as num).toInt();
          } else {
            yield 0;
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchUserDebt stream notice: $e');
        final fallback = await getUserDebt(uid);
        yield fallback;
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  // ---------- ADMIN ----------

  /// Get ALL orders across every user (admin only).
  Future<List<Order>> getAllOrders() async {
    try {
      final snap = await _root.child('orders').get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return [];
      final map = (snap.value as Map).cast<String, dynamic>();
      final orders = map.entries
          .map((e) => Order.fromMap(e.key, e.value as Map))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (e) {
      debugPrint('[DatabaseService] getAllOrders error: $e');
      return [];
    }
  }

  /// Stream real-time semua pesanan siswa untuk Web Admin.
  Stream<List<Order>> watchAllOrders() async* {
    while (true) {
      try {
        await for (final event in _root.child('orders').onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            final orders = val.entries
                .where((e) => e.value is Map)
                .map((e) => Order.fromMap(e.key.toString(), e.value as Map))
                .toList();
            orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            yield orders;
          } else {
            yield <Order>[];
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchAllOrders stream notice: $e');
        yield await getAllOrders();
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Get ALL registered users (admin only).
  Future<List<AppUser>> getAllUsers() async {
    try {
      final snap = await _root.child('users').get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return [];
      final map = (snap.value as Map).cast<String, dynamic>();
      final users = map.entries
          .where((e) => e.value is Map)
          .map((e) => AppUser.fromMap(e.key, e.value as Map))
          .toList();
      users.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return users;
    } catch (e) {
      debugPrint('[DatabaseService] getAllUsers error: $e');
      return [];
    }
  }

  /// Stream real-time semua user terdaftar untuk Web Admin.
  Stream<List<AppUser>> watchAllUsers() async* {
    while (true) {
      try {
        await for (final event in _root.child('users').onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            final users = val.entries
                .where((e) => e.value is Map)
                .map((e) => AppUser.fromMap(e.key.toString(), e.value as Map))
                .toList();
            users.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
            yield users;
          } else {
            yield <AppUser>[];
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchAllUsers stream notice: $e');
        yield await getAllUsers();
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// ACC pengajuan Pay Later (status pending -> confirmed; isPaid tetap false sampai dilunasi).
  Future<void> approvePayLaterOrder(String orderId) async {
    try {
      await _root.child('orders').child(orderId).update({
        'status': 'confirmed',
      }).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] approvePayLaterOrder error: $e');
      rethrow;
    }
  }

  /// Tolak pengajuan Pay Later: ubah status menjadi rejected & kembalikan plafon hutang siswa.
  Future<void> rejectPayLaterOrder(String orderId) async {
    try {
      final snap = await _root.child('orders').child(orderId).get().timeout(_readTimeout);
      if (!snap.exists || snap.value == null) return;

      final orderMap = snap.value as Map;
      final userId = orderMap['userId'] as String?;
      final amount = ((orderMap['amount'] ?? orderMap['totalPrice'] ?? 0) as num).toInt();
      final wasPaid = (orderMap['isPaid'] as bool?) ?? false;
      final prevStatus = (orderMap['status'] as String?) ?? '';

      final updates = <String, dynamic>{
        'orders/$orderId/status': 'rejected',
      };

      if (!wasPaid &&
          prevStatus != 'rejected' &&
          userId != null &&
          userId.isNotEmpty &&
          amount > 0) {
        final currentDebt = await getUserDebt(userId);
        final newDebt = (currentDebt - amount).clamp(0, 100000);
        updates['debts/$userId'] = {
          'amount': newDebt,
          'limit': 100000,
          'lastUpdated': DateTime.now().millisecondsSinceEpoch,
        };
      }

      await _root.update(updates).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] rejectPayLaterOrder error: $e');
      rethrow;
    }
  }

  /// Set paid-status of an order (admin fulfillment). Preserves userId ownership check server-side via rules.
  Future<void> updateOrderPaidStatus(String orderId, bool isPaid) async {
    try {
      final updates = <String, dynamic>{
        'isPaid': isPaid,
        if (isPaid) 'paidAt': DateTime.now().millisecondsSinceEpoch,
        if (!isPaid) 'paidAt': null,
      };
      await _root.child('orders').child(orderId).update(updates).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] updateOrderPaidStatus error: $e');
      rethrow;
    }
  }

  /// Delete a menu item for a day.
  Future<void> deleteMenuItem(String day, String menuId) async {
    try {
      await _root.child('menus').child(day.toLowerCase()).child(menuId).remove().timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] deleteMenuItem error: $e');
      rethrow;
    }
  }

  // ---------- ATTENDANCE (ABSENSI AMBIL) ----------

  /// Stream absensi 1 minggu penuh: `{ senin: { orderId: { pickedUp, pickedUpAt } }, ... }`.
  Stream<Map<String, Map<String, dynamic>>> watchAttendanceForWeek(
    String weekKey,
  ) async* {
    if (weekKey.isEmpty) {
      yield const {};
      return;
    }
    while (true) {
      try {
        await for (final event in _root.child('attendance').child(weekKey).onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            final parsed = <String, Map<String, dynamic>>{};
            val.forEach((dayKey, dayVal) {
              if (dayVal is Map) {
                parsed[dayKey.toString().toLowerCase()] =
                    dayVal.map((k, v) => MapEntry(k.toString(), v));
              }
            });
            yield parsed;
          } else {
            yield <String, Map<String, dynamic>>{};
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchAttendanceForWeek notice: $e');
        yield const {};
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Tandai 1 pesanan sudah/belum diambil pada hari & minggu tertentu.
  Future<void> setOrderAttendance({
    required String weekKey,
    required String dayKey,
    required String orderId,
    required bool pickedUp,
    String? markedByUid,
  }) async {
    try {
      final ref = _root
          .child('attendance')
          .child(weekKey)
          .child(dayKey.toLowerCase())
          .child(orderId);
      if (pickedUp) {
        await ref.set({
          'pickedUp': true,
          'pickedUpAt': DateTime.now().millisecondsSinceEpoch,
          if (markedByUid != null && markedByUid.isNotEmpty)
            'markedBy': markedByUid,
        }).timeout(_writeTimeout);
      } else {
        await ref.remove().timeout(_writeTimeout);
      }
    } catch (e) {
      debugPrint('[DatabaseService] setOrderAttendance error: $e');
      rethrow;
    }
  }

  /// Tandai banyak pesanan sekaligus (misal: Tandai semua diambil).
  Future<void> setBatchOrderAttendance({
    required String weekKey,
    required String dayKey,
    required List<String> orderIds,
    required bool pickedUp,
    String? markedByUid,
  }) async {
    if (orderIds.isEmpty) return;
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final normalizedDay = dayKey.toLowerCase();
      final updates = <String, dynamic>{};
      for (final id in orderIds) {
        updates['attendance/$weekKey/$normalizedDay/$id'] = pickedUp
            ? {
                'pickedUp': true,
                'pickedUpAt': nowMs,
                if (markedByUid != null && markedByUid.isNotEmpty)
                  'markedBy': markedByUid,
              }
            : null;
      }
      await _root.update(updates).timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] setBatchOrderAttendance error: $e');
      rethrow;
    }
  }

  // ---------- MENU TEMPLATES (BANK TEMPLATE LAUK) ----------

  /// Stream bank template lauk (`/menu_templates`) secara real-time.
  Stream<List<MenuTemplate>> watchMenuTemplates() async* {
    while (true) {
      try {
        await for (final event in _root.child('menu_templates').onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            final templates = val.entries
                .where((e) => e.value is Map)
                .map((e) => MenuTemplate.fromMap(e.key.toString(), e.value as Map))
                .toList();
            templates.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            yield templates;
          } else {
            yield <MenuTemplate>[];
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchMenuTemplates notice: $e');
        yield const <MenuTemplate>[];
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Tambah atau perbarui template lauk di `/menu_templates`.
  Future<String> saveMenuTemplate(MenuTemplate template) async {
    try {
      final ref = template.id.isNotEmpty
          ? _root.child('menu_templates').child(template.id)
          : _root.child('menu_templates').push();
      final key = ref.key ?? DateTime.now().millisecondsSinceEpoch.toString();
      await ref.set(template.toMap()).timeout(_writeTimeout);
      return key;
    } catch (e) {
      debugPrint('[DatabaseService] saveMenuTemplate error: $e');
      rethrow;
    }
  }

  /// Hapus template lauk dari `/menu_templates`.
  Future<void> deleteMenuTemplate(String templateId) async {
    try {
      await _root
          .child('menu_templates')
          .child(templateId)
          .remove()
          .timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] deleteMenuTemplate error: $e');
      rethrow;
    }
  }

  // ---------- SUPER OWNER: EXPENSES, AUDIT LOGS, ROLES & SETTINGS ----------

  /// Ubah role akun pengguna (`user` / `admin` / `owner`). Hanya diizinkan untuk Super Owner di RTDB Rules.
  Future<void> updateUserRole(String targetUid, UserRole newRole) async {
    try {
      await _root
          .child('users')
          .child(targetUid)
          .update({'role': newRole.label})
          .timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] updateUserRole error: $e');
      rethrow;
    }
  }

  /// Stream real-time seluruh catatan belanja modal dapur (`/expenses`).
  Stream<List<KitchenExpense>> watchExpenses() async* {
    while (true) {
      try {
        await for (final event in _root.child('expenses').onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            final list = val.entries
                .where((e) => e.value is Map)
                .map((e) => KitchenExpense.fromMap(e.key.toString(), e.value as Map))
                .toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            yield list;
          } else {
            yield <KitchenExpense>[];
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchExpenses notice: $e');
        yield const <KitchenExpense>[];
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Tambah catatan pengeluaran dapur (`/expenses/{id}`).
  Future<String> addExpense(KitchenExpense expense) async {
    try {
      final ref = expense.id.isNotEmpty
          ? _root.child('expenses').child(expense.id)
          : _root.child('expenses').push();
      final key = ref.key ?? DateTime.now().millisecondsSinceEpoch.toString();
      await ref.set(expense.toMap()).timeout(_writeTimeout);
      return key;
    } catch (e) {
      debugPrint('[DatabaseService] addExpense error: $e');
      rethrow;
    }
  }

  /// Hapus catatan pengeluaran dapur.
  Future<void> deleteExpense(String expenseId) async {
    try {
      await _root
          .child('expenses')
          .child(expenseId)
          .remove()
          .timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] deleteExpense error: $e');
      rethrow;
    }
  }

  /// Stream real-time Audit Log aktivitas operasional & Owner (`/audit_logs`).
  Stream<List<AuditLogEntry>> watchAuditLogs({int limit = 200}) async* {
    while (true) {
      try {
        await for (final event
            in _root.child('audit_logs').limitToLast(limit).onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            final logs = val.entries
                .where((e) => e.value is Map)
                .map((e) => AuditLogEntry.fromMap(e.key.toString(), e.value as Map))
                .toList();
            logs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            yield logs;
          } else {
            yield <AuditLogEntry>[];
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchAuditLogs notice: $e');
        yield const <AuditLogEntry>[];
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Catat satu entri Audit Log secara aman (tidak menggagalkan operasi utama jika offline).
  Future<void> appendAuditLog(AuditLogEntry entry) async {
    try {
      await _root
          .child('audit_logs')
          .push()
          .set(entry.toMap())
          .timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] appendAuditLog notice: $e');
    }
  }

  /// Stream pengaturan bisnis Dian Catering (`/settings/business`).
  Stream<BusinessSettings> watchBusinessSettings() async* {
    while (true) {
      try {
        await for (final event in _root.child('settings').child('business').onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            yield BusinessSettings.fromMap(val);
          } else {
            yield const BusinessSettings();
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchBusinessSettings notice: $e');
        yield const BusinessSettings();
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Simpan pengaturan bisnis Dian Catering (`/settings/business`).
  Future<void> saveBusinessSettings(BusinessSettings settings) async {
    try {
      await _root
          .child('settings')
          .child('business')
          .set(settings.toMap())
          .timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] saveBusinessSettings error: $e');
      rethrow;
    }
  }

  /// Stream konfigurasi kunci layar privasi Owner (`/settings/ownerAuth`).
  Stream<OwnerLockConfig> watchOwnerLockConfig() async* {
    while (true) {
      try {
        await for (final event in _root.child('settings').child('ownerAuth').onValue) {
          final val = event.snapshot.value;
          if (val is Map) {
            yield OwnerLockConfig.fromMap(val);
          } else {
            yield const OwnerLockConfig();
          }
        }
        break;
      } catch (e) {
        debugPrint('[DatabaseService] watchOwnerLockConfig notice: $e');
        yield const OwnerLockConfig();
        await Future.delayed(const Duration(seconds: 3));
      }
    }
  }

  /// Simpan konfigurasi kunci layar privasi Owner (`/settings/ownerAuth`).
  Future<void> saveOwnerLockConfig(OwnerLockConfig config) async {
    try {
      await _root
          .child('settings')
          .child('ownerAuth')
          .set(config.toMap())
          .timeout(_writeTimeout);
    } catch (e) {
      debugPrint('[DatabaseService] saveOwnerLockConfig error: $e');
      rethrow;
    }
  }
}
