import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../providers/admin_provider.dart';
import '../../services/database_service.dart';
import 'admin_metrics.dart';
import 'manual_order_dialog.dart';

/// Halaman utama Web Admin — ringkasan operasional dapur, produksi box,
/// dan antrean cepat ACC Pay Later.
class AdminOverviewPage extends ConsumerStatefulWidget {
  const AdminOverviewPage({super.key});

  @override
  ConsumerState<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends ConsumerState<AdminOverviewPage> {
  final Set<String> _busyOrderIds = {};

  Future<void> _approveOrder(Order order) async {
    setState(() => _busyOrderIds.add(order.id));
    try {
      await ref.read(databaseServiceProvider).approvePayLaterOrder(order.id);
      await recordAdminAuditLog(
        ref,
        action: 'order_approved',
        category: 'pesanan',
        summary:
            'ACC Pay Later ${order.userName.isNotEmpty ? order.userName : "siswa"} '
            '(${formatRupiah(order.amount)} · ${summarizeOrderDays(order.days)})',
        targetId: order.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pay Later ${order.userName.isNotEmpty ? order.userName : "siswa"} telah di-ACC.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal ACC pesanan: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _busyOrderIds.remove(order.id));
      }
    }
  }

  Future<void> _rejectOrder(Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Tolak pengajuan Pay Later?',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Pesanan ${order.userName.isNotEmpty ? order.userName : "siswa"} sebesar '
          '${formatRupiah(order.amount)} (${summarizeOrderDays(order.days)}) akan dibatalkan '
          'dan plafon hutang siswa dikembalikan otomatis.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppColors.inkVariant,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Tolak pesanan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busyOrderIds.add(order.id));
    try {
      await ref.read(databaseServiceProvider).rejectPayLaterOrder(order.id);
      await recordAdminAuditLog(
        ref,
        action: 'order_rejected',
        category: 'pesanan',
        summary:
            'Tolak Pay Later ${order.userName.isNotEmpty ? order.userName : "siswa"} '
            '(${formatRupiah(order.amount)} · ${summarizeOrderDays(order.days)})',
        targetId: order.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pengajuan Pay Later ${order.userName.isNotEmpty ? order.userName : "siswa"} ditolak.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menolak pesanan: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _busyOrderIds.remove(order.id));
      }
    }
  }

  Future<void> _openWhatsApp(Order order) async {
    final raw = order.userPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) return;
    final phone = raw.startsWith('0') ? '62${raw.substring(1)}' : raw;
    final msg = Uri.encodeComponent(
      'Halo ${order.userName}, ini admin Dian Catering terkait pengajuan Pay Later '
      '(${summarizeOrderDays(order.days)} · ${formatRupiah(order.amount)}).',
    );
    final uri = Uri.parse('https://wa.me/$phone?text=$msg');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openManualOrder() async {
    final saved = await showManualOrderDialog(context);
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan manual berhasil dicatat.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(adminOrdersProvider);
    final metrics = ref.watch(adminOverviewMetricsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 960;
          final horizontalPad = constraints.maxWidth >= 700 ? 36.0 : 20.0;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: 28,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ==================== HEADER ====================
                    _OverviewHeader(
                      weekLabel: metrics.weekLabel,
                      dateLabel: formatFullDateId(),
                      onManualOrder: _openManualOrder,
                      onOpenAttendance: () => context.go('/admin/attendance'),
                    ),
                    const SizedBox(height: 24),

                    if (ordersAsync.hasError)
                      Container(
                        margin: const EdgeInsets.only(bottom: 18),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'Gagal memuat data pesanan secara langsung. Memuat ulang otomatis...',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: AppColors.error,
                          ),
                        ),
                      ),

                    // ==================== UNIFIED 4-METRIC STRIP ====================
                    _MetricStripCard(
                      metrics: metrics,
                      isWide: constraints.maxWidth >= 820,
                      isLoading: ordersAsync.isLoading && !ordersAsync.hasValue,
                      onTapPending: () => context.go('/admin/orders?filter=pending'),
                      onTapUnpaid: () => context.go('/admin/orders?filter=unpaid'),
                      onTapToday: () => context.go('/admin/attendance'),
                    ),
                    const SizedBox(height: 24),

                    // ==================== 2-COLUMN WORKSPACE ====================
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _WeeklyProductionCard(metrics: metrics),
                                const SizedBox(height: 20),
                                _AttendanceQuickBanner(
                                  metrics: metrics,
                                  onTap: () => context.go('/admin/attendance'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 5,
                            child: _PendingAccQueueCard(
                              pendingOrders: metrics.pendingOrders,
                              busyOrderIds: _busyOrderIds,
                              onApprove: _approveOrder,
                              onReject: _rejectOrder,
                              onChatWa: _openWhatsApp,
                              onViewAll: () =>
                                  context.go('/admin/orders?filter=pending'),
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _PendingAccQueueCard(
                            pendingOrders: metrics.pendingOrders,
                            busyOrderIds: _busyOrderIds,
                            onApprove: _approveOrder,
                            onReject: _rejectOrder,
                            onChatWa: _openWhatsApp,
                            onViewAll: () =>
                                context.go('/admin/orders?filter=pending'),
                          ),
                          const SizedBox(height: 20),
                          _WeeklyProductionCard(metrics: metrics),
                          const SizedBox(height: 20),
                          _AttendanceQuickBanner(
                            metrics: metrics,
                            onTap: () => context.go('/admin/attendance'),
                          ),
                        ],
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OverviewHeader extends StatelessWidget {
  final String weekLabel;
  final String dateLabel;
  final VoidCallback onManualOrder;
  final VoidCallback onOpenAttendance;

  const _OverviewHeader({
    required this.weekLabel,
    required this.dateLabel,
    required this.onManualOrder,
    required this.onOpenAttendance,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 14,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              weekLabel,
              style: GoogleFonts.playfairDisplay(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Operasional dapur · $dateLabel',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                color: AppColors.inkVariant,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: onManualOrder,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Pesanan manual'),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.border, width: 1.1),
                foregroundColor: AppColors.primaryDark,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              ),
            ),
            FilledButton.icon(
              onPressed: onOpenAttendance,
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: const Text('Absensi hari ini'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricStripCard extends StatelessWidget {
  final AdminOverviewMetrics metrics;
  final bool isWide;
  final bool isLoading;
  final VoidCallback onTapPending;
  final VoidCallback onTapUnpaid;
  final VoidCallback onTapToday;

  const _MetricStripCard({
    required this.metrics,
    required this.isWide,
    required this.isLoading,
    required this.onTapPending,
    required this.onTapUnpaid,
    required this.onTapToday,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _MetricCell(
        label: metrics.isWeekend
            ? 'Persiapan ${metrics.targetDay}'
            : 'Porsi hari ini',
        value: isLoading ? '—' : '${metrics.todayBoxes} box',
        sublabel: metrics.isWeekend
            ? 'Akhir pekan · jadwal berikutnya'
            : 'Jadwal ${metrics.targetDay}',
        highlightPrimary: false,
        onTap: onTapToday,
      ),
      _MetricCell(
        label: 'Menunggu ACC',
        value: isLoading ? '—' : '${metrics.pendingCount}',
        sublabel: metrics.pendingCount > 0
            ? 'Pay Later · ${formatRupiah(metrics.pendingAmount)}'
            : 'Tidak ada antrean',
        highlightPrimary: metrics.pendingCount > 0,
        onTap: onTapPending,
      ),
      _MetricCell(
        label: 'Produksi minggu ini',
        value: isLoading ? '—' : '${metrics.weeklyBoxes} box',
        sublabel: '${metrics.weeklyUniqueStudents} siswa memesan',
        highlightPrimary: false,
      ),
      _MetricCell(
        label: 'Tagihan belum lunas',
        value: isLoading ? '—' : formatRupiah(metrics.unpaidTotalAmount),
        sublabel: '${metrics.unpaidOrdersCount} pesanan aktif',
        highlightPrimary: false,
        onTap: onTapUnpaid,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: isWide
          ? IntrinsicHeight(
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    Expanded(child: items[i]),
                    if (i < items.length - 1)
                      const VerticalDivider(
                        width: 1,
                        thickness: 1,
                        indent: 14,
                        endIndent: 14,
                        color: Color(0xFFF3E5D8),
                      ),
                  ],
                ],
              ),
            )
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(child: items[0]),
                    Expanded(child: items[1]),
                  ],
                ),
                const Divider(height: 1, color: Color(0xFFF3E5D8)),
                Row(
                  children: [
                    Expanded(child: items[2]),
                    Expanded(child: items[3]),
                  ],
                ),
              ],
            ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  final String label;
  final String value;
  final String sublabel;
  final bool highlightPrimary;
  final VoidCallback? onTap;

  const _MetricCell({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.highlightPrimary,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.inkVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.playfairDisplay(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: highlightPrimary ? AppColors.primary : AppColors.ink,
              height: 1.15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sublabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: highlightPrimary
                  ? AppColors.primaryDark
                  : AppColors.inkVariant,
              fontWeight: highlightPrimary ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: content,
      ),
    );
  }
}

class _WeeklyProductionCard extends StatelessWidget {
  final AdminOverviewMetrics metrics;

  const _WeeklyProductionCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final maxCount = metrics.boxesPerDay.values.fold<int>(
      0,
      (prev, e) => e > prev ? e : prev,
    );
    final safeMax = maxCount < 4 ? 4 : maxCount;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Produksi box Senin–Jumat',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Jumlah pesanan aktif per hari (${metrics.weekLabel})',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppColors.inkVariant,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.chipBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Target ${metrics.targetDay}: ${metrics.todayBoxes} box',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Vertical Bar Chart
          SizedBox(
            height: 190,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: hariKerja.map((day) {
                final count = metrics.boxesPerDay[day] ?? 0;
                final isToday = day == metrics.targetDay;
                final ratio = count == 0 ? 0.04 : (count / safeMax).clamp(0.08, 1.0);
                final barHeight = 128.0 * ratio;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '$count',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                            color: isToday ? AppColors.primary : AppColors.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 8),
                        AnimatedContainer(
                          duration: AppMotion.page,
                          curve: AppMotion.easeOut,
                          height: barHeight,
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 56),
                          decoration: BoxDecoration(
                            color: isToday
                                ? AppColors.primary
                                : (count > 0
                                    ? AppColors.peach
                                    : AppColors.surfaceVariant),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12),
                              bottom: Radius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          day.substring(0, 3),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                            color: isToday
                                ? AppColors.primary
                                : AppColors.inkVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 20),
          const Divider(color: Color(0xFFF3E5D8), height: 1),
          const SizedBox(height: 16),

          // Rekap proporsi nampan per kelas untuk hari target
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Rekap ${metrics.targetDay} per tingkat:',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  color: AppColors.inkVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              for (final kelas in kelasOptions)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Kelas $kelas · ${metrics.boxesPerClassToday[kelas] ?? 0} box',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttendanceQuickBanner extends StatelessWidget {
  final AdminOverviewMetrics metrics;
  final VoidCallback onTap;

  const _AttendanceQuickBanner({
    required this.metrics,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.peach,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primaryDark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Siap serah terima ${metrics.targetDay}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${metrics.todayBoxes} box terjadwal untuk dicek saat istirahat.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppColors.inkVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          TextButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.arrow_forward_rounded, size: 17),
            iconAlignment: IconAlignment.end,
            label: const Text('Buka absensi ambil'),
          ),
        ],
      ),
    );
  }
}

class _PendingAccQueueCard extends StatelessWidget {
  final List<Order> pendingOrders;
  final Set<String> busyOrderIds;
  final ValueChanged<Order> onApprove;
  final ValueChanged<Order> onReject;
  final ValueChanged<Order> onChatWa;
  final VoidCallback onViewAll;

  const _PendingAccQueueCard({
    required this.pendingOrders,
    required this.busyOrderIds,
    required this.onApprove,
    required this.onReject,
    required this.onChatWa,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final visible = pendingOrders.take(6).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Antrean ACC Pay Later',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        if (pendingOrders.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.selectedPinkAlt,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${pendingOrders.length}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Verifikasi setelah siswa konfirmasi lewat WhatsApp.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.inkVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (visible.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 32,
                    color: AppColors.success,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Semua pengajuan Pay Later sudah diproses',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pengajuan baru dari siswa akan muncul otomatis di sini.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.inkVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < visible.length; i++) ...[
                  _PendingQueueRow(
                    order: visible[i],
                    busy: busyOrderIds.contains(visible[i].id),
                    onApprove: () => onApprove(visible[i]),
                    onReject: () => onReject(visible[i]),
                    onChatWa: visible[i].userPhone.isNotEmpty
                        ? () => onChatWa(visible[i])
                        : null,
                  ),
                  if (i < visible.length - 1)
                    const Divider(color: Color(0xFFF3E5D8), height: 22),
                ],
                if (pendingOrders.length > visible.length) ...[
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: onViewAll,
                    child: Text(
                      '+ ${pendingOrders.length - visible.length} pengajuan lainnya',
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _PendingQueueRow extends StatelessWidget {
  final Order order;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback? onChatWa;

  const _PendingQueueRow({
    required this.order,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    this.onChatWa,
  });

  @override
  Widget build(BuildContext context) {
    final classMajor = [order.userClass, order.userMajor]
        .where((e) => e.trim().isNotEmpty)
        .join(' ');
    final displayName =
        order.userName.isNotEmpty ? order.userName : 'Siswa tanpa nama';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${classMajor.isNotEmpty ? "$classMajor · " : ""}'
                    '${order.days.length} hari (${summarizeOrderDays(order.days)})',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.inkVariant,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              formatRupiah(order.amount),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (onChatWa != null) ...[
              Tooltip(
                message: 'Hubungi via WhatsApp',
                child: InkWell(
                  onTap: busy ? null : onChatWa,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.chat_outlined,
                          size: 15,
                          color: AppColors.inkVariant,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'WA',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            const Spacer(),
            TextButton(
              onPressed: busy ? null : onReject,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.inkVariant,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Tolak',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            FilledButton(
              onPressed: busy ? null : onApprove,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                elevation: 0,
              ),
              child: busy
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'ACC',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}
