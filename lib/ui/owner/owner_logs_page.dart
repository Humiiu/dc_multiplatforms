import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../models/owner_models.dart';
import '../../providers/admin_provider.dart';
import '../admin/admin_metrics.dart';

/// Halaman Log Aktivitas / Audit Log (`/owner/logs`) — khusus Super Owner.
/// Mencatat jejak real-time seluruh aksi penting Admin Dapur maupun Super Owner.
class OwnerLogsPage extends ConsumerStatefulWidget {
  const OwnerLogsPage({super.key});

  @override
  ConsumerState<OwnerLogsPage> createState() => _OwnerLogsPageState();
}

class _OwnerLogsPageState extends ConsumerState<OwnerLogsPage> {
  String _category = 'semua';
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  static const _categories = [
    ('semua', 'Semua'),
    ('pesanan', 'Pesanan'),
    ('menu', 'Menu'),
    ('finansial', 'Finansial'),
    ('akun', 'Akun & Role'),
    ('pengaturan', 'Pengaturan'),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(ownerAuditLogsProvider);
    final allLogs = logsAsync.asData?.value ?? const <AuditLogEntry>[];

    final query = _searchQuery.trim().toLowerCase();
    final filtered = allLogs.where((log) {
      if (_category != 'semua' &&
          log.category.toLowerCase() != _category.toLowerCase()) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay = [
          log.actorName,
          log.actorRole,
          log.summary,
          log.action,
          log.category,
        ].join(' ').toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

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
                    Text(
                      'Log aktivitas',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rekam jejak otomatis seluruh aksi Admin Dapur & Super Owner secara real-time.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        color: AppColors.inkVariant,
                      ),
                    ),
                    const SizedBox(height: 22),

                    // ==================== FILTER & SEARCH ====================
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _categories.map((item) {
                            final (key, label) = item;
                            final selected = _category == key;
                            return AppPressScale(
                              pressedScale: 0.96,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => setState(() => _category = key),
                                  borderRadius: BorderRadius.circular(999),
                                  child: AnimatedContainer(
                                    duration: AppMotion.fast,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.chipBackground,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      label,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? Colors.white
                                            : AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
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
                              hintText: 'Cari pelaku atau aktivitas...',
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
                    const SizedBox(height: 18),

                    // ==================== LOG LIST CARD ====================
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppShadows.cardShadow,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: logsAsync.isLoading && !logsAsync.hasValue
                          ? const Padding(
                              padding: EdgeInsets.all(48),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : filtered.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 52,
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.history_edu_outlined,
                                        size: 36,
                                        color: AppColors.inkVariant,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        allLogs.isEmpty
                                            ? 'Belum ada aktivitas tercatat'
                                            : 'Tidak ada log yang cocok dengan filter',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Setiap ACC/tolak Pay Later, pelunasan, ubah menu, pengeluaran, dan ubah role akan langsung muncul di sini.',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 13,
                                          color: AppColors.inkVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  children: [
                                    for (var i = 0; i < filtered.length; i++) ...[
                                      _AuditLogRow(entry: filtered[i]),
                                      if (i < filtered.length - 1)
                                        const Divider(
                                          color: Color(0xFFF3E5D8),
                                          height: 1,
                                        ),
                                    ],
                                  ],
                                ),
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

class _AuditLogRow extends StatelessWidget {
  final AuditLogEntry entry;

  const _AuditLogRow({required this.entry});

  (IconData, Color, Color) _styleForCategory(String category) {
    return switch (category.toLowerCase()) {
      'pesanan' => (
          Icons.receipt_long_outlined,
          AppColors.chipBackground,
          AppColors.primaryDark,
        ),
      'menu' => (
          Icons.restaurant_menu_outlined,
          AppColors.surfaceVariant,
          AppColors.iconGold,
        ),
      'finansial' => (
          Icons.account_balance_wallet_outlined,
          AppColors.selectedPinkAlt,
          AppColors.primary,
        ),
      'akun' => (
          Icons.manage_accounts_outlined,
          AppColors.selectedPinkAlt,
          AppColors.primaryDark,
        ),
      _ => (
          Icons.tune_rounded,
          AppColors.surfaceVariant,
          AppColors.inkVariant,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = _styleForCategory(entry.category);
    final isOwnerActor = entry.actorRole.toLowerCase() == 'owner';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 19, color: fg),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.summary.isNotEmpty ? entry.summary : entry.action,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      entry.actorName,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkVariant,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isOwnerActor
                            ? AppColors.selectedPinkAlt
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isOwnerActor ? 'Super Owner' : 'Admin Dapur',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isOwnerActor
                              ? AppColors.primary
                              : AppColors.primaryDark,
                        ),
                      ),
                    ),
                    Text(
                      formatOrderDateStamp(entry.createdAt),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppColors.inkVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
