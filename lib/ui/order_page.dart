import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/motion.dart';
import '../core/theme.dart';
import '../models/user.dart';
import '../providers/menu_provider.dart';
import '../providers/order_provider.dart';
import '../providers/user_provider.dart';
import '../services/admin_whatsapp_service.dart';
import 'demo_state.dart';
import 'main_shell.dart';
import 'shared_widgets.dart';

// Unslop tokens for OrderPage (4px grid, Dian Catering warm peach + maroon brand ramp)
const _kEaseOut = AppMotion.easeOut;
const _kHairline = Color(0x14261900); // ink 8%
const _kUnselectedSurface = AppColors.chipBackground; // #FFEBCD warm peach brand surface
const _kSelectedSurface = AppColors.selectedPinkAlt; // #FAECEA warm blush selected
const _kMutedText = Color(0xFF7D6B67);
const _kPlaceholderBg = AppColors.surfaceVariant; // #FFF2E0 soft cream inside peach card
const _kCardShadow = [
  BoxShadow(
    color: Color(0x0A261900),
    blurRadius: 3,
    offset: Offset(0, 1),
  ),
];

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
    final orderTotal = order.selectedDays.length * 20000;

    void handleConfirm() {
      ref.read(demoOrderProvider.notifier).clearDebtPayment();
      if (order.paymentMethod == DemoPaymentMethod.payLater) {
        _showPayLaterConfirmSheet(
          context,
          ref,
          selectedDaysSummary: selectedNames.join(', '),
          total: orderTotal,
        );
      } else {
        context.push('/checkout');
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= kMemberDesktopBreakpoint) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Order',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _SectionHeading(
                                  step: '1',
                                  title: 'Select Days',
                                  meta: order.selectedDays.isEmpty
                                      ? 'Rp 20.000 / box'
                                      : '${order.selectedDays.length} dari ${days.length} hari',
                                ),
                                const SizedBox(height: 12),
                                ...days.map(
                                  (day) => _DayMenuCard(
                                    day: day,
                                    selected:
                                        order.selectedDays.contains(day.key),
                                    onTap: () => ref
                                        .read(demoOrderProvider.notifier)
                                        .toggleDay(day.key),
                                    onPhotoTap: () => _showMenuPreviewSheet(
                                      context,
                                      day: day,
                                      selected:
                                          order.selectedDays.contains(day.key),
                                      onToggle: () => ref
                                          .read(demoOrderProvider.notifier)
                                          .toggleDay(day.key),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                const _SectionHeading(
                                  step: '2',
                                  title: 'Payment Method',
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _PaymentChoice(
                                        selected: order.paymentMethod !=
                                            DemoPaymentMethod.payLater,
                                        title: 'Pay Now',
                                        subtitle: 'QRIS, VA, e-Wallet',
                                        icon: Icons
                                            .account_balance_wallet_outlined,
                                        onTap: () => ref
                                            .read(demoOrderProvider.notifier)
                                            .selectPayment(
                                                DemoPaymentMethod.qris),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _PaymentChoice(
                                        selected: order.paymentMethod ==
                                            DemoPaymentMethod.payLater,
                                        title: 'Pay Later',
                                        subtitle:
                                            'Bayar akhir minggu · maks 100rb',
                                        icon: Icons.schedule_outlined,
                                        onTap: () => ref
                                            .read(demoOrderProvider.notifier)
                                            .selectPayment(
                                                DemoPaymentMethod.payLater),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 28),
                          SizedBox(
                            width: 380,
                            child: _DesktopOrderSummaryCard(
                              selectedCount: order.selectedDays.length,
                              selectedDaysSummary: selectedNames.isEmpty
                                  ? 'Belum dipilih'
                                  : selectedNames.join(', '),
                              paymentLabel:
                                  order.paymentMethod ==
                                          DemoPaymentMethod.payLater
                                      ? 'Pay Later'
                                      : 'Pay Now',
                              total: orderTotal,
                              onConfirm: order.selectedDays.isEmpty
                                  ? null
                                  : handleConfirm,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return SafeArea(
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
                        const SizedBox(height: 24),

                        // ==================== 1. SELECT DAYS ====================
                        _SectionHeading(
                          step: '1',
                          title: 'Select Days',
                          meta: order.selectedDays.isEmpty
                              ? 'Rp 20.000 / box'
                              : '${order.selectedDays.length} dari ${days.length} hari',
                        ),
                        const SizedBox(height: 12),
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
                        const SizedBox(height: 24),

                        // ==================== 2. PAYMENT METHOD ====================
                        const _SectionHeading(
                          step: '2',
                          title: 'Payment Method',
                        ),
                        const SizedBox(height: 12),
                        _PaymentChoice(
                          selected:
                              order.paymentMethod != DemoPaymentMethod.payLater,
                          title: 'Pay Now',
                          subtitle: 'QRIS, Virtual Account, atau e-Wallet',
                          icon: Icons.account_balance_wallet_outlined,
                          onTap: () => ref
                              .read(demoOrderProvider.notifier)
                              .selectPayment(DemoPaymentMethod.qris),
                        ),
                        _PaymentChoice(
                          selected:
                              order.paymentMethod == DemoPaymentMethod.payLater,
                          title: 'Pay Later',
                          subtitle: 'Bayar akhir minggu, maks Rp 100.000',
                          icon: Icons.schedule_outlined,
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
                  total: orderTotal,
                  buttonLabel: 'Confirm Order',
                  onConfirm:
                      order.selectedDays.isEmpty ? null : handleConfirm,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showPayLaterConfirmSheet(
    BuildContext context,
    WidgetRef ref, {
    required String selectedDaysSummary,
    required int total,
  }) {
    bool isSubmitting = false;
    String? errorMessage;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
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
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Konfirmasi Pay Later',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),

                    _PayLaterSummaryRow(
                      label: 'Hari pesanan',
                      value: selectedDaysSummary,
                    ),
                    const Divider(height: 1, color: _kHairline),
                    _PayLaterSummaryRow(
                      label: 'Total tagihan',
                      value: demoRupiah(total),
                      valueColor: AppColors.primary,
                      isBoldValue: true,
                    ),
                    const Divider(height: 1, color: _kHairline),
                    const _PayLaterSummaryRow(
                      label: 'Status awal',
                      value: 'Menunggu ACC Admin',
                    ),
                    const SizedBox(height: 12),

                    Text(
                      'Pesanan Pay Later akan dicatat sebagai pending (plafon maks Rp 100.000). Lanjutkan konfirmasi lewat WhatsApp Admin agar pesanan diproses.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: AppColors.inkVariant,
                        height: 1.45,
                      ),
                    ),

                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          errorMessage!,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.error,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    _OrderConfirmButton(
                      label: 'Ajukan & Chat Admin',
                      isLoading: isSubmitting,
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              setSheetState(() {
                                isSubmitting = true;
                                errorMessage = null;
                              });
                              try {
                                await ref
                                    .read(orderServiceProvider)
                                    .submitCurrentOrder();

                                final profile = ref
                                    .read(currentUserProfileProvider)
                                    .value;
                                if (ctx.mounted) {
                                  Navigator.pop(sheetCtx);
                                }

                                await AdminWhatsappService.open(
                                  purpose: AdminWhatsappPurpose.debtPayment,
                                  name: profile?.name ?? 'Siswa',
                                  kelas: profile?.kelas.label ?? 'Siswa',
                                  total: total,
                                  details: 'Hari: $selectedDaysSummary',
                                );

                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Pesanan Pay Later dicatat. Menunggu ACC Admin.',
                                      ),
                                    ),
                                  );
                                  context.go('/history');
                                }
                              } catch (e) {
                                if (ctx.mounted) {
                                  setSheetState(() {
                                    isSubmitting = false;
                                    errorMessage = e
                                        .toString()
                                        .replaceAll('Exception: ', '');
                                  });
                                }
                              }
                            },
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed:
                            isSubmitting ? null : () => Navigator.pop(sheetCtx),
                        child: Text(
                          'Batal',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Foto besar menu (nested radius: outer 12, inset 8 -> badge 6)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _MenuPhotoImage(
                          imageUrl: day.imageUrl,
                          iconSize: 40,
                        ),
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: _kHairline),
                            ),
                            child: Text(
                              day.displayDayLabel,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        day.displayTitle,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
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
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                if (day.menu.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    day.menu,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.inkVariant,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                _OrderConfirmButton(
                  label: selected ? 'Hapus dari pesanan' : 'Pilih menu ini',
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

class _SectionHeading extends StatelessWidget {
  final String step;
  final String title;
  final String? meta;

  const _SectionHeading({
    required this.step,
    required this.title,
    this.meta,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.center,
          child: Text(
            step,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.sectionTitle.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
        if (meta != null)
          Text(
            meta!,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: _kMutedText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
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
    final hasDescription = day.menu.trim().isNotEmpty;

    return AppPressScale(
      pressedScale: 0.985,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: _kEaseOut,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: selected ? _kSelectedSurface : _kUnselectedSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.2,
          ),
          boxShadow: _kCardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              // Nested radius: outer 16, padding 8 -> photo radius 8
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AppPressScale(
                    pressedScale: 0.95,
                    child: GestureDetector(
                      onTap: onPhotoTap,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 72,
                          height: 72,
                          child: _MenuPhotoImage(
                            imageUrl: day.imageUrl,
                            iconSize: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          day.displayDayLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: selected ? AppColors.primaryDark : _kMutedText,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          day.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink,
                            height: 1.3,
                          ),
                        ),
                        if (hasDescription) ...[
                          const SizedBox(height: 4),
                          Text(
                            day.menu,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: AppColors.inkVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Indikator pilih (20x20, sejajar vertikal dengan radio pembayaran)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: _kEaseOut,
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : const Color(0x33261900),
                        width: 1.2,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 14,
                          )
                        : null,
                  ),
                ],
              ),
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
    return ColoredBox(
      color: _kPlaceholderBg,
      child: Center(
        child: Icon(
          Icons.lunch_dining_outlined,
          size: iconSize,
          color: _kMutedText.withValues(alpha: 0.65),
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
    return AppPressScale(
      pressedScale: 0.985,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: _kEaseOut,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: selected ? _kSelectedSurface : _kUnselectedSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.2,
          ),
          boxShadow: _kCardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    child: Icon(
                      icon,
                      color: selected ? AppColors.primary : AppColors.primaryDark,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: AppColors.inkVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Indikator radio 20x20 (sejajar vertikal dengan checkbox kartu menu)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: _kEaseOut,
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : const Color(0x33261900),
                        width: selected ? 6 : 1.2,
                      ),
                    ),
                  ),
                ],
              ),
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
  final String buttonLabel;
  final VoidCallback? onConfirm;

  const _OrderStickyBar({
    required this.selectedCount,
    required this.selectedDaysSummary,
    required this.total,
    required this.buttonLabel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(color: _kHairline, width: 1),
        ),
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
                          : '$selectedCount hari dipilih',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
                          color: _kMutedText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                switchInCurve: _kEaseOut,
                switchOutCurve: _kEaseOut,
                child: Text(
                  demoRupiah(total),
                  key: ValueKey(total),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _OrderConfirmButton(
            label: buttonLabel,
            onPressed: onConfirm,
          ),
        ],
      ),
    );
  }
}

class _PayLaterSummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isBoldValue;

  const _PayLaterSummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBoldValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              color: AppColors.inkVariant,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: isBoldValue ? FontWeight.w600 : FontWeight.w500,
                color: valueColor ?? AppColors.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderConfirmButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _OrderConfirmButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  State<_OrderConfirmButton> createState() => _OrderConfirmButtonState();
}

class _OrderConfirmButtonState extends State<_OrderConfirmButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;

    return AnimatedScale(
      scale: _pressed && enabled ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: _kEaseOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: _kEaseOut,
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          color: enabled ? AppColors.primary : const Color(0xFFD9C7BC),
          borderRadius: BorderRadius.circular(12),
          boxShadow: enabled
              ? const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enabled ? widget.onPressed : null,
            onHighlightChanged: (v) {
              if (_pressed != v) setState(() => _pressed = v);
            },
            child: Center(
              child: widget.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.2,
                      ),
                    )
                  : Text(
                      widget.label,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopOrderSummaryCard extends StatelessWidget {
  final int selectedCount;
  final String selectedDaysSummary;
  final String paymentLabel;
  final int total;
  final VoidCallback? onConfirm;

  const _DesktopOrderSummaryCard({
    required this.selectedCount,
    required this.selectedDaysSummary,
    required this.paymentLabel,
    required this.total,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEBD2B4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            decoration: const BoxDecoration(
              color: AppColors.surfaceVariant,
              border: Border(
                bottom: BorderSide(color: Color(0xFFF0D8BE)),
              ),
            ),
            child: Text(
              'Ringkasan pesanan',
              style: GoogleFonts.playfairDisplay(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DesktopSummaryRow(
                  label: 'Hari dipilih ($selectedCount)',
                  value: selectedDaysSummary,
                ),
                const SizedBox(height: 10),
                const _DesktopSummaryRow(
                  label: 'Harga per box',
                  value: 'Rp 20.000',
                ),
                const SizedBox(height: 10),
                _DesktopSummaryRow(
                  label: 'Metode bayar',
                  value: paymentLabel,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: Color(0xFFF0D8BE), height: 1),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      'Total',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkVariant,
                      ),
                    ),
                    const Spacer(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 160),
                      switchInCurve: _kEaseOut,
                      switchOutCurve: _kEaseOut,
                      child: Text(
                        demoRupiah(total),
                        key: ValueKey(total),
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _OrderConfirmButton(
                  label: 'Confirm Order',
                  onPressed: onConfirm,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.chipBackground,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Cut-off 21:30 WIB untuk pesanan hari berikutnya.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.inkVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopSummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _DesktopSummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppColors.inkVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
