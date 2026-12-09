import '../../core/constants.dart';
import '../../models/order.dart';

/// Status tampilan pesanan pada Web Admin.
enum AdminOrderStatus {
  pendingAcc,
  unpaidApproved,
  paid,
  rejected,
}

/// Klasifikasi status satu pesanan untuk tampilan & filter admin.
AdminOrderStatus classifyOrderStatus(Order order) {
  final normalized = order.status.toLowerCase().trim();
  if (normalized == 'rejected') return AdminOrderStatus.rejected;
  if (order.isPaid) return AdminOrderStatus.paid;
  if (normalized == 'pending') return AdminOrderStatus.pendingAcc;
  return AdminOrderStatus.unpaidApproved;
}

/// Format nominal Rupiah dengan pemisah titik (contoh: `Rp 100.000`).
String formatRupiah(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final reverseIndex = digits.length - i;
    if (i > 0 && reverseIndex % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '${negative ? '-Rp ' : 'Rp '}$buffer';
}

const List<String> _fullMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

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

const List<String> _fullDays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Label minggu berjalan sesuai konvensi Dian Catering (contoh: `Desember, Minggu 2`).
String currentWeekLabel([DateTime? now]) {
  final dt = now ?? DateTime.now();
  final weekOfMonth = ((dt.day - 1) ~/ 7) + 1;
  return '${_fullMonths[dt.month - 1]}, Minggu $weekOfMonth';
}

/// Format tanggal lengkap bahasa Indonesia (contoh: `Rabu, 9 Desember 2026`).
String formatFullDateId([DateTime? now]) {
  final dt = now ?? DateTime.now();
  return '${_fullDays[dt.weekday - 1]}, ${dt.day} ${_fullMonths[dt.month - 1]} ${dt.year}';
}

/// Format timestamp ringkas untuk Order.date (contoh: `9 Des 2026 • 10:55 WIB`).
String formatOrderDateStamp([DateTime? now]) {
  final dt = now ?? DateTime.now();
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${dt.day} ${_shortMonths[dt.month - 1]} ${dt.year} • $hh:$mm WIB';
}

/// Nama hari operasional target hari ini (Sabtu/Minggu diarahkan ke persiapan Senin).
String operationalDayName([DateTime? now]) {
  final dt = now ?? DateTime.now();
  if (dt.weekday >= 1 && dt.weekday <= 5) {
    return hariKerja[dt.weekday - 1];
  }
  return 'Senin';
}

/// Apakah tanggal sekarang adalah akhir pekan (Sabtu / Minggu).
bool isWeekendNow([DateTime? now]) {
  final dt = now ?? DateTime.now();
  return dt.weekday == DateTime.saturday || dt.weekday == DateTime.sunday;
}

/// Cek apakah dua tanggal berada pada minggu kalender Senin–Minggu yang sama.
bool isSameCalendarWeek(DateTime a, DateTime b) {
  final startA = DateTime(a.year, a.month, a.day)
      .subtract(Duration(days: a.weekday - 1));
  final startB = DateTime(b.year, b.month, b.day)
      .subtract(Duration(days: b.weekday - 1));
  return startA.year == startB.year &&
      startA.month == startB.month &&
      startA.day == startB.day;
}

/// Ringkas daftar hari dalam pesanan (contoh: `Senin–Jumat` atau `Sen, Rab, Jum`).
String summarizeOrderDays(List<String> days) {
  if (days.isEmpty) return '-';
  final normalized = days.map((d) => d.trim().toLowerCase()).toSet();
  if (normalized.length == 5 &&
      hariKerjaDb.every((d) => normalized.contains(d))) {
    return 'Senin–Jumat';
  }
  final ordered = hariKerja
      .where((day) => normalized.contains(day.toLowerCase()))
      .toList();
  if (ordered.isEmpty) return days.join(', ');
  if (ordered.length <= 2) return ordered.join(' & ');
  return ordered.map((d) => d.substring(0, 3)).join(', ');
}

/// Snapshot agregat operasional dapur untuk halaman Overview Admin.
class AdminOverviewMetrics {
  final String weekLabel;
  final String targetDay;
  final bool isWeekend;
  final int todayBoxes;
  final int pendingCount;
  final int pendingAmount;
  final int weeklyBoxes;
  final int weeklyUniqueStudents;
  final int unpaidOrdersCount;
  final int unpaidTotalAmount;
  final Map<String, int> boxesPerDay;
  final Map<String, int> boxesPerClassToday;
  final List<Order> pendingOrders;

  const AdminOverviewMetrics({
    required this.weekLabel,
    required this.targetDay,
    required this.isWeekend,
    required this.todayBoxes,
    required this.pendingCount,
    required this.pendingAmount,
    required this.weeklyBoxes,
    required this.weeklyUniqueStudents,
    required this.unpaidOrdersCount,
    required this.unpaidTotalAmount,
    required this.boxesPerDay,
    required this.boxesPerClassToday,
    required this.pendingOrders,
  });
}

/// Hitung seluruh metrik operasional dari daftar pesanan RTDB.
AdminOverviewMetrics computeAdminOverviewMetrics(
  List<Order> allOrders, {
  DateTime? now,
}) {
  final refNow = now ?? DateTime.now();
  final weekLbl = currentWeekLabel(refNow);
  final targetDay = operationalDayName(refNow);
  final weekend = isWeekendNow(refNow);

  final pendingOrders = <Order>[];
  int pendingAmount = 0;
  int unpaidOrdersCount = 0;
  int unpaidTotalAmount = 0;

  final boxesPerDay = <String, int>{
    for (final d in hariKerja) d: 0,
  };
  final boxesPerClassToday = <String, int>{
    'X': 0,
    'XI': 0,
    'XII': 0,
  };
  final weeklyStudentKeys = <String>{};
  int weeklyBoxes = 0;

  for (final order in allOrders) {
    final status = classifyOrderStatus(order);
    if (status == AdminOrderStatus.rejected) continue;

    if (status == AdminOrderStatus.pendingAcc) {
      pendingOrders.add(order);
      pendingAmount += order.amount;
    }

    if (!order.isPaid) {
      unpaidOrdersCount += 1;
      unpaidTotalAmount += order.amount;
    }

    final inCurrentWeek = order.week.trim().toLowerCase() ==
            weekLbl.toLowerCase() ||
        isSameCalendarWeek(order.createdAt, refNow);

    if (inCurrentWeek) {
      final studentKey = order.userId.isNotEmpty
          ? order.userId
          : '${order.userName.toLowerCase()}_${order.userClass}_${order.userMajor}';
      weeklyStudentKeys.add(studentKey);

      final normalizedDays =
          order.days.map((d) => d.trim().toLowerCase()).toSet();
      for (final day in hariKerja) {
        if (normalizedDays.contains(day.toLowerCase())) {
          boxesPerDay[day] = (boxesPerDay[day] ?? 0) + 1;
          weeklyBoxes += 1;
          if (day == targetDay) {
            final cls = order.userClass.trim().toUpperCase();
            if (boxesPerClassToday.containsKey(cls)) {
              boxesPerClassToday[cls] = (boxesPerClassToday[cls] ?? 0) + 1;
            }
          }
        }
      }
    }
  }

  return AdminOverviewMetrics(
    weekLabel: weekLbl,
    targetDay: targetDay,
    isWeekend: weekend,
    todayBoxes: boxesPerDay[targetDay] ?? 0,
    pendingCount: pendingOrders.length,
    pendingAmount: pendingAmount,
    weeklyBoxes: weeklyBoxes,
    weeklyUniqueStudents: weeklyStudentKeys.length,
    unpaidOrdersCount: unpaidOrdersCount,
    unpaidTotalAmount: unpaidTotalAmount,
    boxesPerDay: boxesPerDay,
    boxesPerClassToday: boxesPerClassToday,
    pendingOrders: pendingOrders,
  );
}
