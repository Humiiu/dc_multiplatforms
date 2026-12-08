import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme.dart';

/// Halaman placeholder sementara untuk modul Web Admin selama fase fondasi.
class AdminPlaceholderPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showBackToKitchen;

  const AdminPlaceholderPage({
    super.key,
    required this.title,
    required this.subtitle,
    this.showBackToKitchen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showBackToKitchen) ...[
                OutlinedButton.icon(
                  onPressed: () => context.go('/admin/overview'),
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: const Text('Kembali ke dapur'),
                ),
                const SizedBox(height: 20),
              ],
              Text(
                title,
                style: GoogleFonts.playfairDisplay(
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: AppColors.inkVariant,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEBD2B4)),
                ),
                child: Text(
                  'Fondasi routing dan proteksi role admin sudah aktif. Modul ini siap diisi pada tahap berikutnya.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    color: AppColors.ink,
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
