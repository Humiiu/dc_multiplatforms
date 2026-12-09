import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../providers/admin_provider.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import 'admin_metrics.dart';

enum _AttendanceFilter { all, remaining, picked }

/// Halaman Absensi Pengambilan Box harian (`/admin/attendance`).
/// Checklist 1-klik tersimpan real-time di RTDB `/attendance/{weekKey}/{day}/{orderId}`
/// lengkap dengan progress bar dan rekap nampan per tingkat (X / XI / XII).
class AdminAttendancePage extends ConsumerStatefulWidget {
  const AdminAttendancePage({super.key});

  @override
  ConsumerState<AdminAttendancePage> createState() =>
      _AdminAttendancePageState();
}

class _AdminAttendancePageState extends ConsumerState<AdminAttendancePage> {
  late String _selectedDay;
  String _selectedKelas = 'Semua';
  _AttendanceFilter _statusFilter = _AttendanceFilter.all;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();
  final Set<String> _busyOrderIds = {};
  bool _batchBusy = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = operationalDayName();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleEntry(AttendanceEntry entry) async {
    final orderId = entry.order.id;
    if (_busyOrderIds.contains(orderId) || _batchBusy) return;

    setState(() => _busyOrderIds.add(orderId));
    try {
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      await ref.read(databaseServiceProvider).setOrderAttendance(
            weekKey: weekStorageKey(),
            dayKey: _selectedDay.toLowerCase(),
            orderId: orderId,
            pickedUp: !entry.pickedUp,
            markedByUid: uid,
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui absensi: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyOrderIds.remove(orderId));
    }
  }

  Future<void> _markAllVisiblePicked(List<AttendanceEntry> remaining) async {
    if (remaining.isEmpty || _batchBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Tandai ${remaining.length} box sudah diambil?',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Seluruh pesanan yang tersisa pada hari $_selectedDay'
          '${_selectedKelas != "Semua" ? " (Kelas $_selectedKelas)" : ""} '
          'akan langsung dicentang sudah diambil.',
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
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Tandai semua'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _batchBusy = true);
    try {
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      await ref.read(databaseServiceProvider).setBatchOrderAttendance(
            weekKey: weekStorageKey(),
            dayKey: _selectedDay.toLowerCase(),
            orderIds: remaining.map((e) => e.order.id).toList(),
            pickedUp: true,
            markedByUid: uid,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${remaining.length} box $_selectedDay ditandai sudah diambil.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menandai semua: $e')),
      );
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(adminOrdersProvider);
    final attendanceAsync = ref.watch(adminAttendanceWeekProvider);
    final allOrders = ordersAsync.asData?.value ?? const <Order>[];
    final weekAttendance =
        attendanceAsync.asData?.value ?? const <String, Map<String, dynamic>>{};
    final overviewMetrics = ref.watch(adminOverviewMetricsProvider);

    final dayAttendanceMap =
        weekAttendance[_selectedDay.toLowerCase()] ?? const <String, dynamic>{};

    final summary = computeAttendanceForDay(
      allOrders: allOrders,
      dayName: _selectedDay,
      dayAttendanceMap: dayAttendanceMap,
    );

    final query = _searchQuery.trim().toLowerCase();
    final visibleEntries = summary.entries.where((entry) {
      if (_selectedKelas != 'Semua' &&
          entry.order.userClass.trim().toUpperCase() != _selectedKelas) {
        return false;
      }
      if (_statusFilter == _AttendanceFilter.remaining && entry.pickedUp) {
        return false;
      }
      if (_statusFilter == _AttendanceFilter.picked && !entry.pickedUp) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = [
          entry.order.userName,
          entry.order.userClass,
          entry.order.userMajor,
          entry.order.userPhone,
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    final visibleRemaining =
        visibleEntries.where((e) => !e.pickedUp).toList();
    final isLoading = (ordersAsync.isLoading && !ordersAsync.hasValue) ||
        (attendanceAsync.isLoading && !attendanceAsync.hasValue);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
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
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 14,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Absensi ambil',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${overviewMetrics.weekLabel} · ${weekdayLabelForCurrentWeek(_selectedDay.toLowerCase())}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: AppColors.inkVariant,
                              ),
                            ),
                          ],
                        ),
                        if (visibleRemaining.isNotEmpty)
                          FilledButton.icon(
                            onPressed: _batchBusy
                                ? null
                                : () => _markAllVisiblePicked(visibleRemaining),
                            icon: _batchBusy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.done_all_rounded, size: 18),
                            label: Text(
                              'Tandai semua diambil (${visibleRemaining.length})',
                            ),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                            ),
                          )
                        else if (summary.totalCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 16,
                                  color: Color(0xFF15803D),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Semua box $_selectedDay sudah diambil',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF15803D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // ==================== DAY SWITCHER ====================
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: hariKerja.map((day) {
                        final selected = day == _selectedDay;
                        final count = overviewMetrics.boxesPerDay[day] ?? 0;
                        final isToday = day == overviewMetrics.targetDay &&
                            !overviewMetrics.isWeekend;
                        return _DayPill(
                          day: day,
                          count: count,
                          selected: selected,
                          isToday: isToday,
                          onTap: () => setState(() {
                            _selectedDay = day;
                          }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // ==================== PROGRESS + REKAP NAMPAN ====================
                    _ProgressAndTrayCard(
                      summary: summary,
                      selectedKelas: _selectedKelas,
                      onSelectKelas: (k) => setState(() => _selectedKelas = k),
                    ),
                    const SizedBox(height: 20),

                    // ==================== STATUS FILTER & SEARCH ====================
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _SmallFilterPill(
                              label: 'Semua',
                              count: summary.totalCount,
                              selected: _statusFilter == _AttendanceFilter.all,
                              onTap: () => setState(
                                () => _statusFilter = _AttendanceFilter.all,
                              ),
                            ),
                            _SmallFilterPill(
                              label: 'Belum diambil',
                              count: summary.remainingCount,
                              selected:
                                  _statusFilter == _AttendanceFilter.remaining,
                              onTap: () => setState(
                                () =>
                                    _statusFilter = _AttendanceFilter.remaining,
                              ),
                            ),
                            _SmallFilterPill(
                              label: 'Sudah diambil',
                              count: summary.pickedCount,
                              selected:
                                  _statusFilter == _AttendanceFilter.picked,
                              onTap: () => setState(
                                () => _statusFilter = _AttendanceFilter.picked,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          width: 260,
                          height: 42,
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              color: AppColors.ink,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari nama siswa atau jurusan...',
                              hintStyle: GoogleFonts.plusJakartaSans(
                                fontSize: 13.5,
                                color: AppColors.inkVariant,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: AppColors.inkVariant,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                      ),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 0,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFF0D8BE),
                                  width: 1,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primary,
                                  width: 1.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ==================== CHECKLIST CARD ====================
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppShadows.cardShadow,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: isLoading
                          ? const Padding(
                              padding: EdgeInsets.all(48),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : visibleEntries.isEmpty
                              ? _EmptyAttendanceView(
                                  dayName: _selectedDay,
                                  hasFilter: _selectedKelas != 'Semua' ||
                                      _statusFilter != _AttendanceFilter.all ||
                                      _searchQuery.isNotEmpty,
                                  onReset: () {
                                    _searchCtrl.clear();
                                    setState(() {
                                      _selectedKelas = 'Semua';
                                      _statusFilter = _AttendanceFilter.all;
                                      _searchQuery = '';
                                    });
                                  },
                                )
                              : Column(
                                  children: [
                                    for (var i = 0;
                                        i < visibleEntries.length;
                                        i++) ...[
                                      _AttendanceRow(
                                        entry: visibleEntries[i],
                                        busy: _busyOrderIds.contains(
                                            visibleEntries[i].order.id),
                                        onToggle: () =>
                                            _toggleEntry(visibleEntries[i]),
                                      ),
                                      if (i < visibleEntries.length - 1)
                                        const Divider(
                                          color: Color(0xFFF3E5D8),
                                          height: 1,
                                        ),
                                    ],
                                  ],
                                ),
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

class _DayPill extends StatelessWidget {
  final String day;
  final int count;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  const _DayPill({
    required this.day,
    required this.count,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      pressedScale: 0.96,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.chipBackground,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isToday ? '$day (Hari ini)' : day,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.ink,
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.primaryDark,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressAndTrayCard extends StatelessWidget {
  final AttendanceDaySummary summary;
  final String selectedKelas;
  final ValueChanged<String> onSelectKelas;

  const _ProgressAndTrayCard({
    required this.summary,
    required this.selectedKelas,
    required this.onSelectKelas,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (summary.progress * 100).round();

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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 16,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progres pengambilan ${summary.dayName}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${summary.pickedCount} / ${summary.totalCount}',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'box sudah diambil',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          color: AppColors.inkVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                '$percent%',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: summary.progress,
              minHeight: 10,
              backgroundColor: AppColors.chipBackground,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: Color(0xFFF3E5D8), height: 1),
          const SizedBox(height: 16),

          // Rekap nampan per tingkat (bisa diklik untuk filter)
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Rekap nampan per tingkat:',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkVariant,
                ),
              ),
              _TrayFilterChip(
                label: 'Semua (${summary.pickedCount}/${summary.totalCount})',
                selected: selectedKelas == 'Semua',
                onTap: () => onSelectKelas('Semua'),
              ),
              for (final kelas in kelasOptions)
                _TrayFilterChip(
                  label:
                      'Kelas $kelas · ${summary.pickedByClass[kelas] ?? 0}/${summary.totalByClass[kelas] ?? 0}',
                  selected: selectedKelas == kelas,
                  onTap: () => onSelectKelas(kelas),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrayFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TrayFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.selectedPinkAlt : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _SmallFilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _SmallFilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.chipBackground,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '$label · $count',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  final AttendanceEntry entry;
  final bool busy;
  final VoidCallback onToggle;

  const _AttendanceRow({
    required this.entry,
    required this.busy,
    required this.onToggle,
  });

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final order = entry.order;
    final status = classifyOrderStatus(order);
    final classMajor = [order.userClass, order.userMajor]
        .where((e) => e.trim().isNotEmpty)
        .join(' ');
    final displayName =
        order.userName.isNotEmpty ? order.userName : 'Siswa tanpa nama';

    return Material(
      color: entry.pickedUp
          ? AppColors.surfaceVariant.withValues(alpha: 0.35)
          : Colors.white,
      child: InkWell(
        onTap: busy ? null : onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          child: Row(
            children: [
              // 1-klik checkbox
              AnimatedContainer(
                duration: AppMotion.fast,
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: entry.pickedUp ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: entry.pickedUp
                        ? AppColors.primary
                        : AppColors.borderSelected,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: busy
                    ? SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: entry.pickedUp
                              ? Colors.white
                              : AppColors.primary,
                        ),
                      )
                    : entry.pickedUp
                        ? const Icon(
                            Icons.check_rounded,
                            size: 17,
                            color: Colors.white,
                          )
                        : null,
              ),
              const SizedBox(width: 16),

              // Nama + kelas
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          displayName,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: entry.pickedUp
                                ? AppColors.inkVariant
                                : AppColors.ink,
                            decoration: entry.pickedUp
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (status == AdminOrderStatus.pendingAcc)
                          _MiniNotePill(
                            label: 'Pending ACC',
                            bg: AppColors.selectedPinkAlt,
                            fg: AppColors.primary,
                          )
                        else if (status == AdminOrderStatus.unpaidApproved)
                          _MiniNotePill(
                            label: 'Pay Later',
                            bg: AppColors.chipBackground,
                            fg: AppColors.iconGold,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${classMajor.isNotEmpty ? classMajor : "Kelas belum diisi"} · ${order.payment}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.inkVariant,
                      ),
                    ),
                  ],
                ),
              ),

              // Status kanan
              if (entry.pickedUp)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entry.pickedUpAt != null
                        ? 'Diambil ${_formatTime(entry.pickedUpAt!)}'
                        : 'Sudah diambil',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF15803D),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.chipBackground,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Tandai ambil',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniNotePill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _MiniNotePill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _EmptyAttendanceView extends StatelessWidget {
  final String dayName;
  final bool hasFilter;
  final VoidCallback onReset;

  const _EmptyAttendanceView({
    required this.dayName,
    required this.hasFilter,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
      child: Column(
        children: [
          const Icon(
            Icons.fact_check_outlined,
            size: 36,
            color: AppColors.inkVariant,
          ),
          const SizedBox(height: 12),
          Text(
            hasFilter
                ? 'Tidak ada siswa yang cocok dengan filter'
                : 'Belum ada pesanan untuk hari $dayName',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilter
                ? 'Ubah filter kelas, status, atau kata kunci pencarian.'
                : 'Pesanan siswa untuk hari $dayName pada minggu ini akan muncul otomatis di sini.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppColors.inkVariant,
            ),
          ),
          if (hasFilter) ...[
            const SizedBox(height: 14),
            TextButton(
              onPressed: onReset,
              child: const Text('Reset filter'),
            ),
          ],
        ],
      ),
    );
  }
}
