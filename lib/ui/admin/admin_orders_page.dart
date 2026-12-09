import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

enum _OrdersFilter { all, pending, unpaid, paid, rejected }

/// Halaman Pesanan & Pay Later Web Admin.
/// Menyediakan filter status, pencarian siswa, ACC/Tolak Pay Later,
/// pelunasan tagihan, dan pencatatan pesanan manual.
class AdminOrdersPage extends ConsumerStatefulWidget {
  final String? initialFilter;

  const AdminOrdersPage({super.key, this.initialFilter});

  @override
  ConsumerState<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends ConsumerState<AdminOrdersPage> {
  late _OrdersFilter _filter;
  String _selectedKelas = 'Semua';
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();
  final Set<String> _busyOrderIds = {};

  @override
  void initState() {
    super.initState();
    _filter = _parseFilter(widget.initialFilter);
  }

  @override
  void didUpdateWidget(covariant AdminOrdersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialFilter != oldWidget.initialFilter &&
        widget.initialFilter != null) {
      setState(() {
        _filter = _parseFilter(widget.initialFilter);
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  _OrdersFilter _parseFilter(String? raw) {
    return switch (raw?.toLowerCase()) {
      'pending' => _OrdersFilter.pending,
      'unpaid' => _OrdersFilter.unpaid,
      'paid' => _OrdersFilter.paid,
      'rejected' => _OrdersFilter.rejected,
      _ => _OrdersFilter.all,
    };
  }

  bool _matchesFilter(Order order, _OrdersFilter filter) {
    final status = classifyOrderStatus(order);
    return switch (filter) {
      _OrdersFilter.all => true,
      _OrdersFilter.pending => status == AdminOrderStatus.pendingAcc,
      _OrdersFilter.unpaid =>
        status == AdminOrderStatus.unpaidApproved ||
            status == AdminOrderStatus.pendingAcc,
      _OrdersFilter.paid => status == AdminOrderStatus.paid,
      _OrdersFilter.rejected => status == AdminOrderStatus.rejected,
    };
  }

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
      if (mounted) setState(() => _busyOrderIds.remove(order.id));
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
          '${formatRupiah(order.amount)} (${summarizeOrderDays(order.days)}) akan ditolak '
          'dan plafon hutang siswa otomatis dikembalikan.',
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
      if (mounted) setState(() => _busyOrderIds.remove(order.id));
    }
  }

  Future<void> _markPaid(Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Tandai pesanan lunas?',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Tagihan ${order.userName.isNotEmpty ? order.userName : "siswa"} sebesar '
          '${formatRupiah(order.amount)} akan ditandai Lunas dan saldo hutang siswa '
          'dikurangi otomatis.',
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
            child: const Text('Konfirmasi lunas'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busyOrderIds.add(order.id));
    try {
      await ref.read(databaseServiceProvider).markPaid(order.id);
      await recordAdminAuditLog(
        ref,
        action: 'order_paid',
        category: 'pesanan',
        summary:
            'Tandai lunas pesanan ${order.userName.isNotEmpty ? order.userName : "siswa"} '
            '(${formatRupiah(order.amount)})',
        targetId: order.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pesanan ${order.userName.isNotEmpty ? order.userName : "siswa"} ditandai lunas.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menandai lunas: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyOrderIds.remove(order.id));
    }
  }

  Future<void> _openWhatsApp(Order order) async {
    final raw = order.userPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) return;
    final phone = raw.startsWith('0') ? '62${raw.substring(1)}' : raw;
    final msg = Uri.encodeComponent(
      'Halo ${order.userName}, ini admin Dian Catering terkait pesanan '
      '(${summarizeOrderDays(order.days)} · ${formatRupiah(order.amount)}).',
    );
    await launchUrl(
      Uri.parse('https://wa.me/$phone?text=$msg'),
      mode: LaunchMode.externalApplication,
    );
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
    final allOrders = ordersAsync.asData?.value ?? const <Order>[];

    final counts = <_OrdersFilter, int>{
      for (final f in _OrdersFilter.values)
        f: allOrders.where((o) => _matchesFilter(o, f)).length,
    };

    final query = _searchQuery.trim().toLowerCase();
    final filtered = allOrders.where((order) {
      if (!_matchesFilter(order, _filter)) return false;
      if (_selectedKelas != 'Semua' &&
          order.userClass.trim().toUpperCase() != _selectedKelas) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = [
          order.userName,
          order.userClass,
          order.userMajor,
          order.userPhone,
          order.week,
          order.payment,
          order.days.join(' '),
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isTable = constraints.maxWidth >= 880;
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
                              'Pesanan & Pay Later',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Verifikasi pengajuan Pay Later, pantau pelunasan, dan catat pesanan manual.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: AppColors.inkVariant,
                              ),
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          onPressed: _openManualOrder,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Pesanan manual'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // ==================== FILTER PILLS & SEARCH ====================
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
                            _FilterPill(
                              label: 'Semua',
                              count: counts[_OrdersFilter.all] ?? 0,
                              selected: _filter == _OrdersFilter.all,
                              onTap: () =>
                                  setState(() => _filter = _OrdersFilter.all),
                            ),
                            _FilterPill(
                              label: 'Pending ACC',
                              count: counts[_OrdersFilter.pending] ?? 0,
                              selected: _filter == _OrdersFilter.pending,
                              urgentDot: (counts[_OrdersFilter.pending] ?? 0) > 0,
                              onTap: () => setState(
                                  () => _filter = _OrdersFilter.pending),
                            ),
                            _FilterPill(
                              label: 'Belum lunas',
                              count: counts[_OrdersFilter.unpaid] ?? 0,
                              selected: _filter == _OrdersFilter.unpaid,
                              onTap: () => setState(
                                  () => _filter = _OrdersFilter.unpaid),
                            ),
                            _FilterPill(
                              label: 'Lunas',
                              count: counts[_OrdersFilter.paid] ?? 0,
                              selected: _filter == _OrdersFilter.paid,
                              onTap: () =>
                                  setState(() => _filter = _OrdersFilter.paid),
                            ),
                            if ((counts[_OrdersFilter.rejected] ?? 0) > 0 ||
                                _filter == _OrdersFilter.rejected)
                              _FilterPill(
                                label: 'Ditolak',
                                count: counts[_OrdersFilter.rejected] ?? 0,
                                selected: _filter == _OrdersFilter.rejected,
                                onTap: () => setState(
                                    () => _filter = _OrdersFilter.rejected),
                              ),
                          ],
                        ),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 240,
                              height: 42,
                              child: TextField(
                                controller: _searchCtrl,
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  color: AppColors.ink,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Cari nama, kelas, hari...',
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
                            Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFF0D8BE),
                                  width: 1,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedKelas,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: AppColors.inkVariant,
                                  ),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.ink,
                                  ),
                                  items: [
                                    const DropdownMenuItem(
                                      value: 'Semua',
                                      child: Text('Semua kelas'),
                                    ),
                                    for (final k in kelasOptions)
                                      DropdownMenuItem(
                                        value: k,
                                        child: Text('Kelas $k'),
                                      ),
                                  ],
                                  onChanged: (v) => setState(
                                    () => _selectedKelas = v ?? 'Semua',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // ==================== ORDERS CARD ====================
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppShadows.cardShadow,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ordersAsync.isLoading && !ordersAsync.hasValue
                          ? const Padding(
                              padding: EdgeInsets.all(48),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : filtered.isEmpty
                              ? _EmptyOrdersView(
                                  hasFilter: _filter != _OrdersFilter.all ||
                                      _searchQuery.isNotEmpty ||
                                      _selectedKelas != 'Semua',
                                  onReset: () {
                                    _searchCtrl.clear();
                                    setState(() {
                                      _filter = _OrdersFilter.all;
                                      _selectedKelas = 'Semua';
                                      _searchQuery = '';
                                    });
                                  },
                                )
                              : isTable
                                  ? _OrdersDesktopTable(
                                      orders: filtered,
                                      busyOrderIds: _busyOrderIds,
                                      onApprove: _approveOrder,
                                      onReject: _rejectOrder,
                                      onMarkPaid: _markPaid,
                                      onChatWa: _openWhatsApp,
                                    )
                                  : _OrdersCompactList(
                                      orders: filtered,
                                      busyOrderIds: _busyOrderIds,
                                      onApprove: _approveOrder,
                                      onReject: _rejectOrder,
                                      onMarkPaid: _markPaid,
                                      onChatWa: _openWhatsApp,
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

class _FilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final bool urgentDot;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    this.urgentDot = false,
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
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.chipBackground,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (urgentDot && !selected) ...[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.ink,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white.withValues(alpha: 0.85)
                        : AppColors.inkVariant,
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

class _OrdersDesktopTable extends StatelessWidget {
  final List<Order> orders;
  final Set<String> busyOrderIds;
  final ValueChanged<Order> onApprove;
  final ValueChanged<Order> onReject;
  final ValueChanged<Order> onMarkPaid;
  final ValueChanged<Order> onChatWa;

  const _OrdersDesktopTable({
    required this.orders,
    required this.busyOrderIds,
    required this.onApprove,
    required this.onReject,
    required this.onMarkPaid,
    required this.onChatWa,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row
        Container(
          color: AppColors.surfaceVariant.withValues(alpha: 0.65),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          child: Row(
            children: [
              _headerCell('Siswa', flex: 3),
              _headerCell('Minggu & hari', flex: 3),
              _headerCell('Metode', flex: 2),
              _headerCell('Total', flex: 2, alignRight: true),
              _headerCell('Status', flex: 2),
              _headerCell('Aksi', flex: 3, alignRight: true),
            ],
          ),
        ),
        for (var i = 0; i < orders.length; i++) ...[
          _DesktopOrderRow(
            order: orders[i],
            busy: busyOrderIds.contains(orders[i].id),
            onApprove: () => onApprove(orders[i]),
            onReject: () => onReject(orders[i]),
            onMarkPaid: () => onMarkPaid(orders[i]),
            onChatWa: orders[i].userPhone.isNotEmpty
                ? () => onChatWa(orders[i])
                : null,
          ),
          if (i < orders.length - 1)
            const Divider(color: Color(0xFFF3E5D8), height: 1),
        ],
      ],
    );
  }

  Widget _headerCell(String text, {required int flex, bool alignRight = false}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.inkVariant,
        ),
      ),
    );
  }
}

class _DesktopOrderRow extends StatelessWidget {
  final Order order;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onMarkPaid;
  final VoidCallback? onChatWa;

  const _DesktopOrderRow({
    required this.order,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onMarkPaid,
    this.onChatWa,
  });

  @override
  Widget build(BuildContext context) {
    final status = classifyOrderStatus(order);
    final classMajor = [order.userClass, order.userMajor]
        .where((e) => e.trim().isNotEmpty)
        .join(' ');
    final displayName =
        order.userName.isNotEmpty ? order.userName : 'Siswa tanpa nama';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Siswa
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  classMajor.isNotEmpty ? classMajor : 'Kelas belum diisi',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppColors.inkVariant,
                  ),
                ),
              ],
            ),
          ),

          // Minggu & hari
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${order.days.length} hari · ${summarizeOrderDays(order.days)}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  order.weekLabel,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppColors.inkVariant,
                  ),
                ),
              ],
            ),
          ),

          // Metode
          Expanded(
            flex: 2,
            child: Text(
              order.payment,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppColors.ink,
              ),
            ),
          ),

          // Total
          Expanded(
            flex: 2,
            child: Text(
              formatRupiah(order.amount),
              textAlign: TextAlign.right,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: status == AdminOrderStatus.rejected
                    ? AppColors.inkVariant
                    : AppColors.ink,
                decoration: status == AdminOrderStatus.rejected
                    ? TextDecoration.lineThrough
                    : null,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Status
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _StatusPill(status: status),
            ),
          ),

          // Aksi
          Expanded(
            flex: 3,
            child: _OrderActionsRow(
              status: status,
              busy: busy,
              orderDate: order.date,
              onApprove: onApprove,
              onReject: onReject,
              onMarkPaid: onMarkPaid,
              onChatWa: onChatWa,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersCompactList extends StatelessWidget {
  final List<Order> orders;
  final Set<String> busyOrderIds;
  final ValueChanged<Order> onApprove;
  final ValueChanged<Order> onReject;
  final ValueChanged<Order> onMarkPaid;
  final ValueChanged<Order> onChatWa;

  const _OrdersCompactList({
    required this.orders,
    required this.busyOrderIds,
    required this.onApprove,
    required this.onReject,
    required this.onMarkPaid,
    required this.onChatWa,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < orders.length; i++) ...[
          Padding(
            padding: const EdgeInsets.all(18),
            child: _CompactOrderTile(
              order: orders[i],
              busy: busyOrderIds.contains(orders[i].id),
              onApprove: () => onApprove(orders[i]),
              onReject: () => onReject(orders[i]),
              onMarkPaid: () => onMarkPaid(orders[i]),
              onChatWa: orders[i].userPhone.isNotEmpty
                  ? () => onChatWa(orders[i])
                  : null,
            ),
          ),
          if (i < orders.length - 1)
            const Divider(color: Color(0xFFF3E5D8), height: 1),
        ],
      ],
    );
  }
}

class _CompactOrderTile extends StatelessWidget {
  final Order order;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onMarkPaid;
  final VoidCallback? onChatWa;

  const _CompactOrderTile({
    required this.order,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onMarkPaid,
    this.onChatWa,
  });

  @override
  Widget build(BuildContext context) {
    final status = classifyOrderStatus(order);
    final classMajor = [order.userClass, order.userMajor]
        .where((e) => e.trim().isNotEmpty)
        .join(' ');
    final displayName =
        order.userName.isNotEmpty ? order.userName : 'Siswa tanpa nama';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                displayName,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            _StatusPill(status: status),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${classMajor.isNotEmpty ? "$classMajor · " : ""}'
          '${order.days.length} hari (${summarizeOrderDays(order.days)}) · ${order.payment}',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppColors.inkVariant,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              formatRupiah(order.amount),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            _OrderActionsRow(
              status: status,
              busy: busy,
              orderDate: order.date,
              onApprove: onApprove,
              onReject: onReject,
              onMarkPaid: onMarkPaid,
              onChatWa: onChatWa,
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final AdminOrderStatus status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      AdminOrderStatus.pendingAcc => (
          'Pending ACC',
          AppColors.selectedPinkAlt,
          AppColors.primary,
        ),
      AdminOrderStatus.unpaidApproved => (
          'Belum lunas',
          AppColors.chipBackground,
          AppColors.iconGold,
        ),
      AdminOrderStatus.paid => (
          'Lunas',
          AppColors.successSoft,
          const Color(0xFF15803D),
        ),
      AdminOrderStatus.rejected => (
          'Ditolak',
          const Color(0xFFF3ECEB),
          AppColors.inkVariant,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _OrderActionsRow extends StatelessWidget {
  final AdminOrderStatus status;
  final bool busy;
  final String orderDate;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onMarkPaid;
  final VoidCallback? onChatWa;

  const _OrderActionsRow({
    required this.status,
    required this.busy,
    required this.orderDate,
    required this.onApprove,
    required this.onReject,
    required this.onMarkPaid,
    this.onChatWa,
  });

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const Align(
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onChatWa != null &&
            (status == AdminOrderStatus.pendingAcc ||
                status == AdminOrderStatus.unpaidApproved)) ...[
          IconButton(
            tooltip: 'Chat WhatsApp siswa',
            onPressed: onChatWa,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.chat_outlined,
              size: 18,
              color: AppColors.inkVariant,
            ),
          ),
          const SizedBox(width: 4),
        ],
        if (status == AdminOrderStatus.pendingAcc) ...[
          TextButton(
            onPressed: onReject,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.inkVariant,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Tolak',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          FilledButton(
            onPressed: onApprove,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              elevation: 0,
            ),
            child: Text(
              'ACC',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ] else if (status == AdminOrderStatus.unpaidApproved) ...[
          OutlinedButton(
            onPressed: onMarkPaid,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.borderSelected, width: 1.1),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Tandai lunas',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ] else if (status == AdminOrderStatus.paid) ...[
          Text(
            orderDate.isNotEmpty ? orderDate.split('•').first.trim() : 'Selesai',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: AppColors.inkVariant,
            ),
          ),
        ] else ...[
          Text(
            'Dibatalkan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: AppColors.inkVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyOrdersView extends StatelessWidget {
  final bool hasFilter;
  final VoidCallback onReset;

  const _EmptyOrdersView({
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
            Icons.receipt_long_outlined,
            size: 36,
            color: AppColors.inkVariant,
          ),
          const SizedBox(height: 12),
          Text(
            hasFilter
                ? 'Tidak ada pesanan yang cocok dengan filter'
                : 'Belum ada pesanan masuk',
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
                ? 'Coba ubah status filter, kelas, atau kata kunci pencarian.'
                : 'Pesanan siswa dari aplikasi maupun Web Member akan langsung muncul di sini.',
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
