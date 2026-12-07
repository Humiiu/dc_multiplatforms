import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../services/admin_whatsapp_service.dart';
import 'shared_widgets.dart';

/// Bottom sheet Info Katering bersama (dipakai di Home [?] dan Profile).
/// Flat langsung di atas permukaan sheet (tanpa card-in-sheet) dan memakai
/// `useRootNavigator: true` agar menutupi BottomNavigationBar penuh.
void showCateringInfoSheet(
  BuildContext context, {
  required String userName,
  required String userClass,
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 18),
              Text(
                'Info Katering',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              const _FlatInfoRow(
                label: 'Batas pesan',
                value: '21:30 WIB',
                note: 'Untuk menu hari berikutnya',
              ),
              const Divider(height: 1, color: AppColors.divider),
              const _FlatInfoRow(
                label: 'Pengantaran',
                value: 'Senin–Jumat',
                note: '11:30–12:00 WIB di sekolah',
              ),
              const Divider(height: 1, color: AppColors.divider),
              const _FlatInfoRow(
                label: 'Harga',
                value: 'Rp 20.000 / box',
                note: 'Flat untuk semua menu harian',
              ),
              const Divider(height: 1, color: AppColors.divider),
              const _FlatInfoRow(
                label: 'Pay Later',
                value: 'Maks Rp 100.000',
                note: 'Konfirmasi admin, lunasi tiap Jumat',
              ),
              const SizedBox(height: 22),
              DemoPrimaryButton(
                label: 'Chat Admin',
                icon: Icons.chat_bubble_outline_rounded,
                onPressed: () {
                  Navigator.pop(sheetContext);
                  AdminWhatsappService.open(
                    purpose: AdminWhatsappPurpose.other,
                    name: userName,
                    kelas: userClass,
                    details: 'Halo admin, saya mau tanya soal katering',
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Bottom sheet Hubungi Admin bersama (dipakai di Home & Profile).
/// Flat langsung di atas permukaan sheet (tanpa card-in-sheet) dan memakai
/// `useRootNavigator: true` agar menutupi BottomNavigationBar penuh.
void showContactAdminSheet(
  BuildContext context, {
  required String userName,
  required String userClass,
  int debtAmount = 0,
  String debtPeriod = 'Minggu ini',
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 18),
              Text(
                'Hubungi Admin',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pilih topik chat WhatsApp',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.inkVariant,
                ),
              ),
              const SizedBox(height: 12),
              _FlatTopicRow(
                icon: Icons.restaurant_menu_rounded,
                title: 'Request menu & alergi',
                onTap: () {
                  Navigator.pop(sheetContext);
                  AdminWhatsappService.open(
                    purpose: AdminWhatsappPurpose.allergyPreference,
                    name: userName,
                    kelas: userClass,
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.divider),
              _FlatTopicRow(
                icon: Icons.receipt_long_outlined,
                title: 'Konfirmasi Pay Later',
                onTap: () {
                  Navigator.pop(sheetContext);
                  AdminWhatsappService.open(
                    purpose: AdminWhatsappPurpose.debtPayment,
                    name: userName,
                    kelas: userClass,
                    total: debtAmount,
                    periode: debtPeriod,
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.divider),
              _FlatTopicRow(
                icon: Icons.report_gmailerrorred_rounded,
                title: 'Kendala pesanan',
                onTap: () {
                  Navigator.pop(sheetContext);
                  AdminWhatsappService.open(
                    purpose: AdminWhatsappPurpose.complaint,
                    name: userName,
                    kelas: userClass,
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.divider),
              _FlatTopicRow(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Tanya hal lain',
                onTap: () {
                  Navigator.pop(sheetContext);
                  AdminWhatsappService.open(
                    purpose: AdminWhatsappPurpose.other,
                    name: userName,
                    kelas: userClass,
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: const Color(0xFFD8C6BA),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}

class _FlatInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final String note;

  const _FlatInfoRow({
    required this.label,
    required this.value,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkVariant,
                  ),
                ),
              ),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            note,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _FlatTopicRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _FlatTopicRow({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.inkVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
