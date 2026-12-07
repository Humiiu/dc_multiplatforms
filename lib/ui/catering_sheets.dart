import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../services/admin_whatsapp_service.dart';
import 'shared_widgets.dart';

/// Bottom sheet Info Katering bersama (dipakai di Home [?] dan Profile).
/// Menggunakan `useRootNavigator: true` agar menutupi BottomNavigationBar penuh.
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 16),
              Text(
                'Info Katering',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Jadwal & aturan pesan Dian Catering',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.inkVariant,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppShadows.cardShadow,
                ),
                child: const Column(
                  children: [
                    _InfoKeyValueRow(
                      label: 'Batas pesan',
                      value: '21:30 WIB',
                      note: 'Untuk menu hari berikutnya',
                    ),
                    _SheetDivider(),
                    _InfoKeyValueRow(
                      label: 'Pengantaran',
                      value: 'Senin–Jumat',
                      note: 'Tiba di sekolah jam 11:30–12:00 WIB',
                    ),
                    _SheetDivider(),
                    _InfoKeyValueRow(
                      label: 'Harga',
                      value: 'Rp 20.000 / box',
                      note: 'Harga flat untuk semua menu harian',
                    ),
                    _SheetDivider(),
                    _InfoKeyValueRow(
                      label: 'Pay Later',
                      value: 'Maks Rp 100.000',
                      note: 'Konfirmasi admin & lunasi tiap Jumat',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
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
/// Menggunakan `useRootNavigator: true` agar menutupi BottomNavigationBar penuh.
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 16),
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
                'Pilih topik biar chat WhatsApp langsung terisi',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.inkVariant,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppShadows.cardShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Column(
                    children: [
                      _ContactTopicRow(
                        icon: Icons.restaurant_menu_rounded,
                        title: 'Request menu & alergi',
                        subtitle: 'Saran lauk atau info alergi makanan',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          AdminWhatsappService.open(
                            purpose: AdminWhatsappPurpose.allergyPreference,
                            name: userName,
                            kelas: userClass,
                          );
                        },
                      ),
                      const _SheetDivider(indent: 50),
                      _ContactTopicRow(
                        icon: Icons.receipt_long_outlined,
                        title: 'Konfirmasi Pay Later',
                        subtitle: 'Konfirmasi ngutang atau bayar tagihan',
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
                      const _SheetDivider(indent: 50),
                      _ContactTopicRow(
                        icon: Icons.report_gmailerrorred_rounded,
                        title: 'Kendala pesanan',
                        subtitle: 'Pesanan kurang, salah, atau terlambat',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          AdminWhatsappService.open(
                            purpose: AdminWhatsappPurpose.complaint,
                            name: userName,
                            kelas: userClass,
                          );
                        },
                      ),
                      const _SheetDivider(indent: 50),
                      _ContactTopicRow(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'Tanya hal lain',
                        subtitle: 'Bantuan umum soal jadwal & akun',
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
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: const Color(0xFFD8C6BA),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}

class _SheetDivider extends StatelessWidget {
  final double indent;
  const _SheetDivider({this.indent = 16});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: indent,
      endIndent: 16,
      color: const Color(0xFFF2E8E0),
    );
  }
}

class _InfoKeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final String note;

  const _InfoKeyValueRow({
    required this.label,
    required this.value,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkVariant,
                  ),
                ),
              ),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            note,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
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

class _ContactTopicRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ContactTopicRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 14),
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
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: AppColors.inkVariant,
                        height: 1.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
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
