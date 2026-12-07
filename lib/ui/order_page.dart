import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../providers/menu_provider.dart';
import 'demo_state.dart';
import 'shared_widgets.dart';

class OrderPage extends ConsumerWidget {
  const OrderPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(demoOrderProvider);
    final days = ref.watch(orderDaysProvider);
    final selectedNames = days
        .where((day) => order.selectedDays.contains(day.key))
        .map((day) => day.name)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                backgroundColor: Colors.white,
                onRefresh: () async {
                  ref.invalidate(weeklyMenuProvider);
                  await Future.delayed(const Duration(milliseconds: 500));
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    const DemoTopBar(),
                    const SizedBox(height: 8),
                    Text(
                      'Your Order',
                      style: AppTextStyles.welcome,
                    ),
                    const SizedBox(height: 22),

                    // ==================== 1. SELECT DAYS ====================
                    _NumberedTitle(
                      number: '1',
                      title: 'Select Days',
                      trailing: order.selectedDays.isEmpty
                          ? null
                          : Text(
                              '${order.selectedDays.length} hari',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),
                    ...days.map(
                      (day) => _DayMenuCard(
                        day: day,
                        selected: order.selectedDays.contains(day.key),
                        onTap: () => ref
                            .read(demoOrderProvider.notifier)
                            .toggleDay(day.key),
                        onPhotoTap: () => _showMenuPreviewSheet(
                          context,
                          day: day,
                          selected: order.selectedDays.contains(day.key),
                          onToggle: () => ref
                              .read(demoOrderProvider.notifier)
                              .toggleDay(day.key),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),

                    // ==================== 2. PAYMENT METHOD ====================
                    const _NumberedTitle(
                      number: '2',
                      title: 'Payment Method',
                    ),
                    const SizedBox(height: 14),
                    _PaymentChoice(
                      selected: order.paymentMethod == DemoPaymentMethod.qris,
                      title: 'Pay Now',
                      subtitle:
                          'Bayar langsung via QRIS, Virtual Account, atau e-Wallet.',
                      icon: Icons.account_balance_wallet_outlined,
                      onTap: () => ref
                          .read(demoOrderProvider.notifier)
                          .selectPayment(DemoPaymentMethod.qris),
                    ),
                    _PaymentChoice(
                      selected:
                          order.paymentMethod == DemoPaymentMethod.payLater,
                      title: 'Pay Later',
                      subtitle: 'Bayar di akhir minggu (maks Rp 100.000).',
                      icon: Icons.access_time,
                      onTap: () => ref
                          .read(demoOrderProvider.notifier)
                          .selectPayment(DemoPaymentMethod.payLater),
                    ),
                  ],
                ),
              ),
            ),

            // ==================== STICKY CHECKOUT BAR ====================
            _OrderStickyBar(
              selectedCount: order.selectedDays.length,
              selectedDaysSummary: selectedNames.join(', '),
              total: order.total,
              onConfirm: order.selectedDays.isEmpty
                  ? null
                  : () => context.push('/checkout'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMenuPreviewSheet(
    BuildContext context, {
    required DemoDay day,
    required bool selected,
    required VoidCallback onToggle,
  }) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8C6BA),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Foto besar menu
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _MenuPhotoImage(
                          imageUrl: day.imageUrl,
                          iconSize: 44,
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: AppShadows.subtle,
                            ),
                            child: Text(
                              day.displayDayLabel,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        day.displayTitle,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      demoRupiah(day.price),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                if (day.menu.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    day.menu,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.inkVariant,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 22),

                DemoPrimaryButton(
                  label: selected ? 'Hapus dari Pesanan' : 'Pilih Menu Ini',
                  onPressed: () {
                    onToggle();
                    Navigator.pop(sheetCtx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NumberedTitle extends StatelessWidget {
  final String number;
  final String title;
  final Widget? trailing;

  const _NumberedTitle({
    required this.number,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Center(
            child: Text(number, style: AppTextStyles.button),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.sectionTitle.copyWith(fontSize: 21),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _DayMenuCard extends StatelessWidget {
  final DemoDay day;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onPhotoTap;

  const _DayMenuCard({
    required this.day,
    required this.selected,
    required this.onTap,
    required this.onPhotoTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: selected ? AppColors.selectedPinkAlt : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
        boxShadow: selected ? null : AppShadows.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Thumbnail foto makanan (ketuk untuk preview besar)
                GestureDetector(
                  onTap: onPhotoTap,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 78,
                      height: 78,
                      child: _MenuPhotoImage(
                        imageUrl: day.imageUrl,
                        iconSize: 28,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 13),

                // Detail hari, judul lauk utama, deskripsi & harga
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        day.displayDayLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        day.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                          height: 1.25,
                        ),
                      ),
                      if (day.menu.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          day.menu,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            color: AppColors.inkVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      Text(
                        demoRupiah(day.price),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Indikator centang
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: selected
                        ? null
                        : Border.all(
                            color: const Color(0xFFD7C9C7),
                            width: 1.2,
                          ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 15,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuPhotoImage extends StatelessWidget {
  final String? imageUrl;
  final double iconSize;

  const _MenuPhotoImage({
    required this.imageUrl,
    required this.iconSize,
  });

  Widget _buildPlaceholder() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFE0A8),
            Color(0xFFFFF2E0),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.lunch_dining_outlined,
          size: iconSize,
          color: AppColors.primaryDark.withValues(alpha: 0.45),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    if (url == null || url.isEmpty) {
      return _buildPlaceholder();
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (context, _) => _buildPlaceholder(),
      errorWidget: (context, _, __) => _buildPlaceholder(),
    );
  }
}

class _PaymentChoice extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _PaymentChoice({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: selected ? AppColors.selectedPinkAlt : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
        boxShadow: selected ? null : AppShadows.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.primary, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.inkVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color:
                      selected ? AppColors.primary : const Color(0xFF9A8F8F),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderStickyBar extends StatelessWidget {
  final int selectedCount;
  final String selectedDaysSummary;
  final int total;
  final VoidCallback? onConfirm;

  const _OrderStickyBar({
    required this.selectedCount,
    required this.selectedDaysSummary,
    required this.total,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(color: AppColors.divider, width: 1),
        ),
        boxShadow: AppShadows.bar,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedCount == 0
                          ? 'Belum ada hari dipilih'
                          : 'Total ($selectedCount hari)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkVariant,
                      ),
                    ),
                    if (selectedDaysSummary.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        selectedDaysSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                demoRupiah(total),
                style: GoogleFonts.playfairDisplay(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DemoPrimaryButton(
            label: 'Confirm Order',
            onPressed: onConfirm,
          ),
        ],
      ),
    );
  }
}
