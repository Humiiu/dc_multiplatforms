import 'package:dc_multiplatforms/models/order.dart';
import 'package:dc_multiplatforms/models/owner_models.dart';
import 'package:dc_multiplatforms/ui/owner/owner_metrics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('hashOwnerPassword', () {
    test('menghasilkan hash SHA-256 64-hex deterministik dan berbeda untuk input berbeda', () {
      final h1 = hashOwnerPassword('rahasia123');
      final h2 = hashOwnerPassword('  rahasia123  ');
      final h3 = hashOwnerPassword('berbeda');

      expect(h1.length, 64);
      expect(h1, h2);
      expect(h1, isNot(h3));
    });
  });

  group('computeOwnerFinanceSummary', () {
    test('menghitung omzet, modal, laba bersih, margin, dan 4 minggu terakhir dengan akurat', () {
      final now = DateTime(2026, 12, 9, 13, 0); // Rabu minggu 2026-12-07
      final lastWeek = DateTime(2026, 12, 2, 10, 0); // minggu 2026-11-30

      final orders = [
        Order(
          id: 'o1',
          userId: 'u1',
          days: ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat'],
          amount: 100000,
          payment: 'QRIS',
          isPaid: true,
          status: 'confirmed',
          createdAt: now,
        ),
        Order(
          id: 'o2',
          userId: 'u2',
          days: ['Rabu', 'Kamis'],
          amount: 40000,
          payment: 'Pay Later',
          isPaid: false,
          status: 'confirmed',
          createdAt: now,
        ),
        Order(
          id: 'o3',
          userId: 'u3',
          days: ['Senin', 'Selasa'],
          amount: 40000,
          payment: 'Pay Later',
          isPaid: false,
          status: 'rejected',
          createdAt: now,
        ),
        Order(
          id: 'o4',
          userId: 'u4',
          days: ['Senin', 'Selasa', 'Rabu'],
          amount: 60000,
          payment: 'QRIS',
          isPaid: true,
          status: 'confirmed',
          createdAt: lastWeek,
        ),
      ];

      final expenses = [
        KitchenExpense(
          id: 'e1',
          title: 'Belanja ayam',
          category: 'Bahan baku',
          amount: 70000,
          weekKey: '2026-12-07',
          weekLabel: 'Desember, Minggu 2',
          createdAt: now,
        ),
        KitchenExpense(
          id: 'e2',
          title: 'Box kemasan',
          category: 'Kemasan',
          amount: 20000,
          weekKey: '2026-11-30',
          weekLabel: 'Desember, Minggu 1',
          createdAt: lastWeek,
        ),
      ];

      final summary = computeOwnerFinanceSummary(orders, expenses, now: now);

      expect(summary.lastFourWeeks.length, 4);
      // Minggu berjalan: omzet 140.000 (100k lunas + 40k piutang; rejected diabaikan), modal 70.000 -> laba 70.000 (50%)
      expect(summary.currentWeek.paidRevenue, 100000);
      expect(summary.currentWeek.unpaidRevenue, 40000);
      expect(summary.currentWeek.totalRevenue, 140000);
      expect(summary.currentWeek.expenseTotal, 70000);
      expect(summary.currentWeek.netProfit, 70000);
      expect(summary.currentWeek.marginPercent, 50.0);
      expect(summary.currentWeek.boxCount, 7);

      // Minggu lalu (index 2)
      expect(summary.lastFourWeeks[2].totalRevenue, 60000);
      expect(summary.lastFourWeeks[2].expenseTotal, 20000);
      expect(summary.lastFourWeeks[2].netProfit, 40000);

      // All-time
      expect(summary.allTimePaidRevenue, 160000);
      expect(summary.allTimeUnpaidReceivables, 40000);
      expect(summary.allTimeExpenses, 90000);
      expect(summary.allTimeNetProfit, 110000);
    });
  });

  group('Owner models serialization', () {
    test('KitchenExpense, AuditLogEntry & BusinessSettings roundtrip', () {
      final now = DateTime(2026, 12, 9, 14, 0);
      final exp = KitchenExpense(
        id: 'e1',
        title: 'Gas 3kg',
        category: 'Gas & operasional',
        amount: 22000,
        weekKey: '2026-12-07',
        weekLabel: 'Desember, Minggu 2',
        note: 'Warung depan',
        createdAt: now,
      );
      final expParsed = KitchenExpense.fromMap('e1', exp.toMap());
      expect(expParsed.title, 'Gas 3kg');
      expect(expParsed.amount, 22000);

      final log = AuditLogEntry(
        id: 'l1',
        action: 'role_changed',
        category: 'akun',
        actorUid: 'u0',
        actorName: 'Humiiu',
        actorRole: 'owner',
        summary: 'Ubah role Budi ke Admin Dapur',
        createdAt: now,
      );
      final logParsed = AuditLogEntry.fromMap('l1', log.toMap());
      expect(logParsed.actorRole, 'owner');
      expect(logParsed.summary, 'Ubah role Budi ke Admin Dapur');

      const settings = BusinessSettings(
        adminWhatsApp: '628123456789',
        pricePerBox: 22000,
        maxPayLaterLimit: 120000,
        cutoffTime: '21:00',
        autoLockMinutes: 10,
      );
      final settingsParsed = BusinessSettings.fromMap(settings.toMap());
      expect(settingsParsed.adminWhatsApp, '628123456789');
      expect(settingsParsed.pricePerBox, 22000);
      expect(settingsParsed.autoLockMinutes, 10);
    });
  });
}
