import 'dart:convert';

import '../../models/order.dart';
import '../../models/owner_models.dart';
import '../admin/admin_metrics.dart';

/// Agregat omzet, modal, dan laba bersih untuk satu minggu kalender (Senin–Minggu).
class WeeklyFinanceBucket {
  final String weekKey; // YYYY-MM-DD (Senin)
  final String shortLabel; // e.g. "7 Des"
  final String weekLabel; // e.g. "Desember, Minggu 2"
  final int paidRevenue;
  final int unpaidRevenue;
  final int expenseTotal;
  final int boxCount;

  const WeeklyFinanceBucket({
    required this.weekKey,
    required this.shortLabel,
    required this.weekLabel,
    required this.paidRevenue,
    required this.unpaidRevenue,
    required this.expenseTotal,
    required this.boxCount,
  });

  int get totalRevenue => paidRevenue + unpaidRevenue;
  int get netProfit => totalRevenue - expenseTotal;
  int get cashProfit => paidRevenue - expenseTotal;
  double get marginPercent =>
      totalRevenue == 0 ? 0 : (netProfit / totalRevenue) * 100;
}

/// Ringkasan lengkap finansial Super Owner (minggu berjalan + tren 4 minggu).
class OwnerFinanceSummary {
  final WeeklyFinanceBucket currentWeek;
  final List<WeeklyFinanceBucket> lastFourWeeks; // urutan kronologis lama -> baru
  final int allTimePaidRevenue;
  final int allTimeUnpaidReceivables;
  final int allTimeExpenses;

  const OwnerFinanceSummary({
    required this.currentWeek,
    required this.lastFourWeeks,
    required this.allTimePaidRevenue,
    required this.allTimeUnpaidReceivables,
    required this.allTimeExpenses,
  });

  int get allTimeTotalRevenue => allTimePaidRevenue + allTimeUnpaidReceivables;
  int get allTimeNetProfit => allTimeTotalRevenue - allTimeExpenses;
}

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agt',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Hitung ringkasan finansial 4 minggu terakhir + akumulasi keseluruhan.
OwnerFinanceSummary computeOwnerFinanceSummary(
  List<Order> allOrders,
  List<KitchenExpense> allExpenses, {
  DateTime? now,
}) {
  final refNow = now ?? DateTime.now();
  final currentMonday = DateTime(refNow.year, refNow.month, refNow.day)
      .subtract(Duration(days: refNow.weekday - 1));

  // Siapkan 4 bucket minggu: 3 minggu lalu -> minggu ini
  final weekMondays = <DateTime>[
    for (var offset = 3; offset >= 0; offset--)
      currentMonday.subtract(Duration(days: offset * 7)),
  ];

  final paidByWeek = <String, int>{};
  final unpaidByWeek = <String, int>{};
  final boxesByWeek = <String, int>{};
  final expenseByWeek = <String, int>{};

  for (final monday in weekMondays) {
    final key = weekStorageKey(monday);
    paidByWeek[key] = 0;
    unpaidByWeek[key] = 0;
    boxesByWeek[key] = 0;
    expenseByWeek[key] = 0;
  }

  int allTimePaid = 0;
  int allTimeUnpaid = 0;
  for (final order in allOrders) {
    if (classifyOrderStatus(order) == AdminOrderStatus.rejected) continue;
    if (order.isPaid) {
      allTimePaid += order.amount;
    } else {
      allTimeUnpaid += order.amount;
    }

    final key = weekStorageKey(order.createdAt);
    if (paidByWeek.containsKey(key)) {
      if (order.isPaid) {
        paidByWeek[key] = (paidByWeek[key] ?? 0) + order.amount;
      } else {
        unpaidByWeek[key] = (unpaidByWeek[key] ?? 0) + order.amount;
      }
      boxesByWeek[key] = (boxesByWeek[key] ?? 0) + order.days.length;
    }
  }

  int allTimeExpenses = 0;
  for (final exp in allExpenses) {
    allTimeExpenses += exp.amount;
    final key =
        exp.weekKey.isNotEmpty ? exp.weekKey : weekStorageKey(exp.createdAt);
    if (expenseByWeek.containsKey(key)) {
      expenseByWeek[key] = (expenseByWeek[key] ?? 0) + exp.amount;
    }
  }

  final buckets = weekMondays.map((monday) {
    final key = weekStorageKey(monday);
    return WeeklyFinanceBucket(
      weekKey: key,
      shortLabel: '${monday.day} ${_shortMonths[monday.month - 1]}',
      weekLabel: currentWeekLabel(monday),
      paidRevenue: paidByWeek[key] ?? 0,
      unpaidRevenue: unpaidByWeek[key] ?? 0,
      expenseTotal: expenseByWeek[key] ?? 0,
      boxCount: boxesByWeek[key] ?? 0,
    );
  }).toList();

  return OwnerFinanceSummary(
    currentWeek: buckets.last,
    lastFourWeeks: buckets,
    allTimePaidRevenue: allTimePaid,
    allTimeUnpaidReceivables: allTimeUnpaid,
    allTimeExpenses: allTimeExpenses,
  );
}

/// Hash deterministik pure-Dart (salted SHA-256) untuk verifikasi password kunci layar Owner.
/// Tidak menambah dependency baru agar tetap ringan & kompatibel di Web/Mobile.
String hashOwnerPassword(String plain, {String salt = 'diancatering_owner_v1'}) {
  final input = utf8.encode('$salt::${plain.trim()}');
  return _sha256Hex(input);
}

String _sha256Hex(List<int> bytes) {
  const k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  int h0 = 0x6a09e667;
  int h1 = 0xbb67ae85;
  int h2 = 0x3c6ef372;
  int h3 = 0xa54ff53a;
  int h4 = 0x510e527f;
  int h5 = 0x9b05688c;
  int h6 = 0x1f83d9ab;
  int h7 = 0x5be0cd19;

  int rotr(int x, int n) => ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

  final bitLen = bytes.length * 8;
  final padded = <int>[...bytes, 0x80];
  while ((padded.length % 64) != 56) {
    padded.add(0);
  }
  for (var shift = 56; shift >= 0; shift -= 8) {
    padded.add((bitLen >> shift) & 0xff);
  }

  final w = List<int>.filled(64, 0);
  for (var offset = 0; offset < padded.length; offset += 64) {
    for (var i = 0; i < 16; i++) {
      final j = offset + i * 4;
      w[i] = ((padded[j] << 24) |
              (padded[j + 1] << 16) |
              (padded[j + 2] << 8) |
              padded[j + 3]) &
          0xffffffff;
    }
    for (var i = 16; i < 64; i++) {
      final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ ((w[i - 15] & 0xffffffff) >>> 3);
      final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ ((w[i - 2] & 0xffffffff) >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }

    int a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;
    for (var i = 0; i < 64; i++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ ((~e & 0xffffffff) & g);
      final temp1 = (h + s1 + ch + k[i] + w[i]) & 0xffffffff;
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & 0xffffffff;

      h = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xffffffff;
    }

    h0 = (h0 + a) & 0xffffffff;
    h1 = (h1 + b) & 0xffffffff;
    h2 = (h2 + c) & 0xffffffff;
    h3 = (h3 + d) & 0xffffffff;
    h4 = (h4 + e) & 0xffffffff;
    h5 = (h5 + f) & 0xffffffff;
    h6 = (h6 + g) & 0xffffffff;
    h7 = (h7 + h) & 0xffffffff;
  }

  return [h0, h1, h2, h3, h4, h5, h6, h7]
      .map((v) => v.toRadixString(16).padLeft(8, '0'))
      .join();
}
