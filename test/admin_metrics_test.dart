import 'package:dc_multiplatforms/models/order.dart';
import 'package:dc_multiplatforms/ui/admin/admin_metrics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatRupiah', () {
    test('memformat nominal ribuan hingga jutaan dengan titik', () {
      expect(formatRupiah(0), 'Rp 0');
      expect(formatRupiah(20000), 'Rp 20.000');
      expect(formatRupiah(100000), 'Rp 100.000');
      expect(formatRupiah(1250000), 'Rp 1.250.000');
      expect(formatRupiah(-40000), '-Rp 40.000');
    });
  });

  group('summarizeOrderDays', () {
    test('meringkas 5 hari penuh menjadi Senin–Jumat', () {
      expect(
        summarizeOrderDays(['Jumat', 'Senin', 'Rabu', 'Selasa', 'Kamis']),
        'Senin–Jumat',
      );
    });

    test('meringkas 1-2 hari penuh dan 3-4 hari singkat', () {
      expect(summarizeOrderDays(['Senin']), 'Senin');
      expect(summarizeOrderDays(['Rabu', 'Senin']), 'Senin & Rabu');
      expect(summarizeOrderDays(['Senin', 'Rabu', 'Jumat']), 'Sen, Rab, Jum');
    });
  });

  group('classifyOrderStatus', () {
    final now = DateTime(2026, 12, 9, 10, 0);

    test('mengklasifikasikan keempat status pesanan admin dengan tepat', () {
      final pending = Order(
        id: '1',
        userId: 'u1',
        days: ['Senin'],
        amount: 20000,
        payment: 'Pay Later',
        isPaid: false,
        status: 'pending',
        createdAt: now,
      );
      final approvedUnpaid = Order(
        id: '2',
        userId: 'u2',
        days: ['Selasa'],
        amount: 20000,
        payment: 'Pay Later',
        isPaid: false,
        status: 'confirmed',
        createdAt: now,
      );
      final paid = Order(
        id: '3',
        userId: 'u3',
        days: ['Rabu'],
        amount: 20000,
        payment: 'QRIS',
        isPaid: true,
        status: 'confirmed',
        createdAt: now,
      );
      final rejected = Order(
        id: '4',
        userId: 'u4',
        days: ['Kamis'],
        amount: 20000,
        payment: 'Pay Later',
        isPaid: false,
        status: 'rejected',
        createdAt: now,
      );

      expect(classifyOrderStatus(pending), AdminOrderStatus.pendingAcc);
      expect(
          classifyOrderStatus(approvedUnpaid), AdminOrderStatus.unpaidApproved);
      expect(classifyOrderStatus(paid), AdminOrderStatus.paid);
      expect(classifyOrderStatus(rejected), AdminOrderStatus.rejected);
    });
  });

  group('computeAdminOverviewMetrics', () {
    test('menghitung produksi mingguan, kelas target hari ini, dan mengecualikan ditolak', () {
      // Rabu, 9 Desember 2026 -> Desember, Minggu 2
      final wednesday = DateTime(2026, 12, 9, 10, 30);

      final orders = [
        Order(
          id: 'o1',
          userId: 'u1',
          userName: 'Alya',
          userClass: 'XII',
          userMajor: 'RPL',
          week: 'Desember, Minggu 2',
          days: ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat'],
          amount: 100000,
          payment: 'QRIS',
          isPaid: true,
          status: 'confirmed',
          createdAt: wednesday,
        ),
        Order(
          id: 'o2',
          userId: 'u2',
          userName: 'Budi',
          userClass: 'XI',
          userMajor: 'DKV',
          week: 'Desember, Minggu 2',
          days: ['Rabu', 'Jumat'],
          amount: 40000,
          payment: 'Pay Later',
          isPaid: false,
          status: 'pending',
          createdAt: wednesday,
        ),
        Order(
          id: 'o3',
          userId: 'u3',
          userName: 'Citra',
          userClass: 'X',
          userMajor: 'TKJ',
          week: 'Desember, Minggu 1',
          days: ['Senin', 'Selasa'],
          amount: 40000,
          payment: 'Pay Later',
          isPaid: false,
          status: 'confirmed',
          createdAt: DateTime(2026, 12, 1, 9, 0),
        ),
        // Pesanan ditolak harus dikecualikan dari semua hitungan aktif
        Order(
          id: 'o4',
          userId: 'u4',
          userName: 'Deni',
          userClass: 'XII',
          userMajor: 'RPL',
          week: 'Desember, Minggu 2',
          days: ['Rabu'],
          amount: 20000,
          payment: 'Pay Later',
          isPaid: false,
          status: 'rejected',
          createdAt: wednesday,
        ),
      ];

      final m = computeAdminOverviewMetrics(orders, now: wednesday);

      expect(m.weekLabel, 'Desember, Minggu 2');
      expect(m.targetDay, 'Rabu');
      expect(m.isWeekend, isFalse);
      expect(m.todayBoxes, 2); // Alya + Budi (Deni rejected)
      expect(m.weeklyBoxes, 7); // 5 + 2
      expect(m.weeklyUniqueStudents, 2);
      expect(m.pendingCount, 1);
      expect(m.pendingAmount, 40000);
      expect(m.unpaidOrdersCount, 2); // Budi + Citra (lintas minggu tetap dihitung)
      expect(m.unpaidTotalAmount, 80000);
      expect(m.boxesPerClassToday['XII'], 1);
      expect(m.boxesPerClassToday['XI'], 1);
      expect(m.boxesPerClassToday['X'], 0);
    });
  });
}
