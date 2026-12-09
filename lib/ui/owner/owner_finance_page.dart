import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../models/owner_models.dart';
import '../../providers/admin_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/database_service.dart';
import '../admin/admin_metrics.dart';
import 'owner_metrics.dart';

/// Halaman Laporan Finansial & Pencatatan Modal Dapur (`/owner/finance`).
/// Khusus Super Owner.
class OwnerFinancePage extends ConsumerStatefulWidget {
  const OwnerFinancePage({super.key});

  @override
  ConsumerState<OwnerFinancePage> createState() => _OwnerFinancePageState();
}

class _OwnerFinancePageState extends ConsumerState<OwnerFinancePage> {
  Future<void> _openAddExpenseDialog() async {
    final added = await showDialog<bool>(
      context: context,
      builder: (context) => const _AddExpenseDialog(),
    );
    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengeluaran dapur berhasil dicatat.')),
      );
    }
  }

  Future<void> _deleteExpense(KitchenExpense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Hapus catatan pengeluaran?',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Catatan "${expense.title}" sebesar ${formatRupiah(expense.amount)} akan dihapus dari buku kas dapur.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppColors.inkVariant,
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(databaseServiceProvider).deleteExpense(expense.id);
      await recordAdminAuditLog(
        ref,
        action: 'expense_deleted',
        category: 'finansial',
        summary:
            'Hapus pengeluaran "${expense.title}" (${formatRupiah(expense.amount)})',
        targetId: expense.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan pengeluaran dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus pengeluaran: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(adminOrdersProvider);
    final expensesAsync = ref.watch(ownerExpensesProvider);
    final summary = ref.watch(ownerFinanceSummaryProvider);
    final expenses = expensesAsync.asData?.value ?? const <KitchenExpense>[];
    final current = summary.currentWeek;
    final isLoading = (ordersAsync.isLoading && !ordersAsync.hasValue) ||
        (expensesAsync.isLoading && !expensesAsync.hasValue);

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
                              'Laporan finansial',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${current.weekLabel} · Ringkasan omzet, belanja modal, dan laba bersih.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: AppColors.inkVariant,
                              ),
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          onPressed: _openAddExpenseDialog,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Catat pengeluaran'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ==================== 4-METRIC STRIP ====================
                    _FinanceMetricStrip(
                      summary: summary,
                      isWide: constraints.maxWidth >= 820,
                      isLoading: isLoading,
                    ),
                    const SizedBox(height: 24),

                    // ==================== CHART + EXPENSE LEDGER ====================
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: _FourWeekFinanceChartCard(
                              buckets: summary.lastFourWeeks,
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 5,
                            child: _ExpenseLedgerCard(
                              expenses: expenses,
                              onAdd: _openAddExpenseDialog,
                              onDelete: _deleteExpense,
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _FourWeekFinanceChartCard(
                            buckets: summary.lastFourWeeks,
                          ),
                          const SizedBox(height: 20),
                          _ExpenseLedgerCard(
                            expenses: expenses,
                            onAdd: _openAddExpenseDialog,
                            onDelete: _deleteExpense,
                          ),
                        ],
                      ),
                    const SizedBox(height: 28),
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

class _FinanceMetricStrip extends StatelessWidget {
  final OwnerFinanceSummary summary;
  final bool isWide;
  final bool isLoading;

  const _FinanceMetricStrip({
    required this.summary,
    required this.isWide,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final cur = summary.currentWeek;
    final marginStr = cur.totalRevenue > 0
        ? 'Margin ${cur.marginPercent.toStringAsFixed(0)}%'
        : 'Belum ada transaksi';

    final items = [
      _FinanceMetricCell(
        label: 'Omzet minggu ini',
        value: isLoading ? '—' : formatRupiah(cur.totalRevenue),
        sublabel:
            'Lunas ${formatRupiah(cur.paidRevenue)} · ${cur.boxCount} box',
      ),
      _FinanceMetricCell(
        label: 'Modal belanja',
        value: isLoading ? '—' : formatRupiah(cur.expenseTotal),
        sublabel: 'Pengeluaran minggu ini',
      ),
      _FinanceMetricCell(
        label: 'Laba bersih',
        value: isLoading ? '—' : formatRupiah(cur.netProfit),
        sublabel: marginStr,
        valueColor: cur.netProfit < 0 ? AppColors.error : AppColors.primary,
      ),
      _FinanceMetricCell(
        label: 'Total piutang aktif',
        value: isLoading ? '—' : formatRupiah(summary.allTimeUnpaidReceivables),
        sublabel:
            'Kas masuk total ${formatRupiah(summary.allTimePaidRevenue)}',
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

class _FinanceMetricCell extends StatelessWidget {
  final String label;
  final String value;
  final String sublabel;
  final Color? valueColor;

  const _FinanceMetricCell({
    required this.label,
    required this.value,
    required this.sublabel,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.playfairDisplay(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: valueColor ?? AppColors.ink,
                height: 1.15,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sublabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: AppColors.inkVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _FourWeekFinanceChartCard extends StatelessWidget {
  final List<WeeklyFinanceBucket> buckets;

  const _FourWeekFinanceChartCard({required this.buckets});

  @override
  Widget build(BuildContext context) {
    int maxVal = 100000;
    for (final b in buckets) {
      if (b.totalRevenue > maxVal) maxVal = b.totalRevenue;
      if (b.expenseTotal > maxVal) maxVal = b.expenseTotal;
      if (b.netProfit > maxVal) maxVal = b.netProfit;
    }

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
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Perbandingan 4 minggu terakhir',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Omzet kotor, modal belanja, dan laba bersih per minggu',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppColors.inkVariant,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: const [
                  _LegendDot(color: AppColors.peach, label: 'Omzet'),
                  _LegendDot(color: AppColors.borderSelected, label: 'Modal'),
                  _LegendDot(color: AppColors.primary, label: 'Laba'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 26),

          // Grouped Bars
          SizedBox(
            height: 196,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < buckets.length; i++)
                  Expanded(
                    child: _WeekBarGroup(
                      bucket: buckets[i],
                      maxVal: maxVal,
                      isCurrent: i == buckets.length - 1,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          const Divider(color: Color(0xFFF3E5D8), height: 1),
          const SizedBox(height: 14),

          // Compact numeric breakdown table
          for (var i = buckets.length - 1; i >= 0; i--) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      i == buckets.length - 1
                          ? '${buckets[i].shortLabel} (Minggu ini)'
                          : 'Minggu ${buckets[i].shortLabel}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: i == buckets.length - 1
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      formatRupiah(buckets[i].totalRevenue),
                      textAlign: TextAlign.right,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.inkVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '-${formatRupiah(buckets[i].expenseTotal)}',
                      textAlign: TextAlign.right,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.inkVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      formatRupiah(buckets[i].netProfit),
                      textAlign: TextAlign.right,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: buckets[i].netProfit < 0
                            ? AppColors.error
                            : AppColors.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekBarGroup extends StatelessWidget {
  final WeeklyFinanceBucket bucket;
  final int maxVal;
  final bool isCurrent;

  const _WeekBarGroup({
    required this.bucket,
    required this.maxVal,
    required this.isCurrent,
  });

  double _barHeight(int amount) {
    if (amount <= 0) return 6;
    return (142.0 * (amount / maxVal)).clamp(10.0, 142.0);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _SingleBar(
                height: _barHeight(bucket.totalRevenue),
                color: AppColors.peach,
                tooltip: 'Omzet: ${formatRupiah(bucket.totalRevenue)}',
              ),
              const SizedBox(width: 5),
              _SingleBar(
                height: _barHeight(bucket.expenseTotal),
                color: AppColors.borderSelected,
                tooltip: 'Modal: ${formatRupiah(bucket.expenseTotal)}',
              ),
              const SizedBox(width: 5),
              _SingleBar(
                height: _barHeight(bucket.netProfit.clamp(0, maxVal)),
                color: AppColors.primary,
                tooltip: 'Laba: ${formatRupiah(bucket.netProfit)}',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            bucket.shortLabel,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
              color: isCurrent ? AppColors.primary : AppColors.inkVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SingleBar extends StatelessWidget {
  final double height;
  final Color color;
  final String tooltip;

  const _SingleBar({
    required this.height,
    required this.color,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: AnimatedContainer(
        duration: AppMotion.page,
        curve: AppMotion.easeOut,
        width: 16,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(6),
            bottom: Radius.circular(3),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.inkVariant,
          ),
        ),
      ],
    );
  }
}

class _ExpenseLedgerCard extends StatelessWidget {
  final List<KitchenExpense> expenses;
  final VoidCallback onAdd;
  final ValueChanged<KitchenExpense> onDelete;

  const _ExpenseLedgerCard({
    required this.expenses,
    required this.onAdd,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final visible = expenses.take(12).toList();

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
                    Text(
                      'Belanja modal dapur',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Catat pembelian bahan, kemasan, dan gas.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.inkVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Catat'),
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
                    Icons.receipt_outlined,
                    size: 30,
                    color: AppColors.inkVariant,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada catatan pengeluaran',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Catat belanja bahan baku agar laba bersih & margin terhitung otomatis.',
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              visible[i].title,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    visible[i].category,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                                Text(
                                  visible[i].weekLabel.isNotEmpty
                                      ? visible[i].weekLabel
                                      : formatOrderDateStamp(visible[i].createdAt)
                                          .split('•')
                                          .first
                                          .trim(),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    color: AppColors.inkVariant,
                                  ),
                                ),
                              ],
                            ),
                            if (visible[i].note.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                visible[i].note,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: AppColors.inkVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '-${formatRupiah(visible[i].amount)}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus',
                            onPressed: () => onDelete(visible[i]),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: AppColors.inkVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (i < visible.length - 1)
                    const Divider(color: Color(0xFFF3E5D8), height: 22),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _AddExpenseDialog extends ConsumerStatefulWidget {
  const _AddExpenseDialog();

  @override
  ConsumerState<_AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends ConsumerState<_AddExpenseDialog> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _category = expenseCategories.first;
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final rawAmount = _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(rawAmount) ?? 0;

    if (title.isEmpty) {
      setState(() => _errorText = 'Nama pengeluaran wajib diisi.');
      return;
    }
    if (amount <= 0) {
      setState(() => _errorText = 'Masukkan nominal pengeluaran yang valid.');
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final now = DateTime.now();
      final profile = ref.read(currentUserProfileProvider).asData?.value;
      final expense = KitchenExpense(
        id: '',
        title: title,
        category: _category,
        amount: amount,
        weekKey: weekStorageKey(now),
        weekLabel: currentWeekLabel(now),
        note: _noteCtrl.text.trim(),
        createdBy: profile?.name ?? 'Super Owner',
        createdAt: now,
      );
      final key = await ref.read(databaseServiceProvider).addExpense(expense);
      await recordAdminAuditLog(
        ref,
        action: 'expense_added',
        category: 'finansial',
        summary: 'Catat pengeluaran "$title" (${formatRupiah(amount)} · $_category)',
        targetId: key,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Gagal menyimpan pengeluaran: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Catat belanja modal',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _titleCtrl,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Keperluan belanja',
                  hintText: 'Contoh: Belanja ayam 10 kg & bumbu',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountCtrl,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  hintText: 'Contoh: 350000',
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Kategori',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: expenseCategories.map((cat) {
                  final selected = cat == _category;
                  return InkWell(
                    onTap: _saving ? null : () => setState(() => _category = cat),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.chipBackground,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        cat,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.ink,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _noteCtrl,
                enabled: !_saving,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Contoh: Pasar pagi, stok untuk Senin–Rabu',
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorText!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: AppColors.error,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan pengeluaran'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
