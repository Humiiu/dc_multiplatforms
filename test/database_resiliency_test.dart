import 'package:flutter_test/flutter_test.dart';
import 'package:dc_multiplatforms/services/database_service.dart';

void main() {
  group('DatabaseService Resiliency & Safe Fallback Tests', () {
    late DatabaseService db;

    setUp(() {
      db = DatabaseService();
    });

    test('getUser returns null on offline/uninitialized state without hanging', () async {
      final user = await db.getUser('test_uid');
      expect(user, isNull);
    });

    test('isUsernameTaken returns false on offline/uninitialized state without hanging', () async {
      final taken = await db.isUsernameTaken('unknown_user');
      expect(taken, isFalse);
    });

    test('isPhoneRegistered returns false on offline/uninitialized state without hanging', () async {
      final registered = await db.isPhoneRegistered('08123456789');
      expect(registered, isFalse);
    });

    test('getUserDebt returns 0 on offline/uninitialized state without hanging', () async {
      final debt = await db.getUserDebt('test_uid');
      expect(debt, equals(0));
    });

    test('getWeeklyMenu returns empty map on offline/uninitialized state without hanging', () async {
      final menus = await db.getWeeklyMenu();
      expect(menus, isEmpty);
    });

    test('getUserOrders returns empty list on offline/uninitialized state without hanging', () async {
      final orders = await db.getUserOrders('test_uid');
      expect(orders, isEmpty);
    });

    test('watchUserDebt handles empty uid gracefully and emits 0', () async {
      final debtStream = db.watchUserDebt('');
      final firstVal = await debtStream.first;
      expect(firstVal, equals(0));
    });

    test('watchUserOrders handles empty uid gracefully and emits empty list', () async {
      final ordersStream = db.watchUserOrders('');
      final firstVal = await ordersStream.first;
      expect(firstVal, isEmpty);
    });
  });
}
