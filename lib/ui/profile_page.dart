import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../models/user.dart';
import '../providers/user_provider.dart';
import '../services/admin_whatsapp_service.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import 'shared_widgets.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProfileProvider);
    final user = userAsync.value;

    final displayName = (user != null && user.name.isNotEmpty) ? user.name : 'Humiiu';
    final displayUsername = (user != null && user.username.isNotEmpty) ? '@${user.username}' : '@humiiu';
    final kelasLabel = user != null ? user.kelas.label : 'XII';
    final jurusanLabel = user != null ? user.jurusan.label : 'MIPA';
    final displayClass = 'Kelas $kelasLabel';
    final displayClassMajor = '$kelasLabel · $jurusanLabel';
    final displayPhone = (user != null && user.phone.isNotEmpty) ? user.phone : '0899-XXXX-XXXX';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(currentUserProfileProvider);
            await Future.delayed(const Duration(milliseconds: 600));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              // ==================== TOP BAR KONSISTEN ====================
              const DemoTopBar(),
              const SizedBox(height: 8),

              Text(
                'Profile',
                style: AppTextStyles.welcome,
              ),
              const SizedBox(height: 4),
              Text(
                'Atur akun dan info katering kamu',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),

              // ==================== KARTU PROFIL SISWA ====================
              _ProfileHeaderCard(
                user: user,
                displayName: displayName,
                displayPhone: displayPhone,
                displayClassMajor: displayClassMajor,
                onEditProfileTap: () => context.push('/edit-profile'),
              ),
              const SizedBox(height: 24),

              // ==================== SECTION 1: ACCOUNT ====================
              const _SectionTitle(title: 'Account'),
              _ProfileActionCard(
                icon: Icons.alternate_email_rounded,
                tileColor: AppColors.primary,
                iconColor: Colors.white,
                title: 'Username',
                subtitle: displayUsername,
                onTap: () => _showChangeUsernameSheet(context, ref, user),
              ),
              const SizedBox(height: 10),
              _ProfileActionCard(
                icon: Icons.lock_outline_rounded,
                tileColor: AppColors.gold,
                iconColor: AppColors.ink,
                title: 'Ubah Password',
                subtitle: 'Ganti password akun kamu',
                onTap: () => _showChangePasswordSheet(context, ref),
              ),
              const SizedBox(height: 22),

              // ==================== SECTION 2: SUPPORT ====================
              const _SectionTitle(title: 'Support'),
              _ProfileActionCard(
                icon: Icons.headset_mic_outlined,
                tileColor: AppColors.primary,
                iconColor: Colors.white,
                title: 'Hubungi Admin',
                subtitle: 'Chat admin via WhatsApp',
                onTap: () => _showAdminSheet(context, displayName, displayClass),
              ),
              const SizedBox(height: 10),
              _ProfileActionCard(
                icon: Icons.schedule_rounded,
                tileColor: AppColors.tertiaryContainer,
                iconColor: AppColors.tertiary,
                title: 'Info Katering',
                subtitle: 'Jadwal antar & batas order',
                onTap: () => _showCateringRulesSheet(context),
              ),
              const SizedBox(height: 26),

              // ==================== KELUAR AKUN ====================
              Center(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _confirmSignOut(context, ref),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.logout_rounded,
                            size: 19,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Logout',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== BOTTOM SHEET: KETENTUAN KATERING ====================
  void _showCateringRulesSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Ketentuan Pemesanan',
                style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 4),
              Text(
                'Panduan jadwal dan operasional Dian Catering',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              const _RuleInfoTile(
                icon: Icons.access_time_filled_rounded,
                title: 'Batas Cut-off Malam',
                description: 'Pemesanan untuk esok hari ditutup tepat pukul 21:30 WIB setiap malam.',
              ),
              const SizedBox(height: 12),
              const _RuleInfoTile(
                icon: Icons.lunch_dining_rounded,
                title: 'Pengiriman ke Sekolah',
                description: 'Katering diantar setiap hari Senin–Jumat pukul 11:30–12:00 WIB (jam istirahat).',
              ),
              const SizedBox(height: 12),
              const _RuleInfoTile(
                icon: Icons.payments_rounded,
                title: 'Harga Flat & Plafon Pay Later',
                description: 'Harga flat Rp 20.000/box. Batas maksimal hutang Pay Later sebesar Rp 100.000.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== UBAH USERNAME BOTTOM SHEET ====================
  void _showChangeUsernameSheet(BuildContext context, WidgetRef ref, AppUser? user) {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil belum aktif. Silakan login terlebih dahulu.')),
      );
      return;
    }

    final usernameController = TextEditingController(text: user.username);
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Ubah Username',
                style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 6),
              Text(
                'Username digunakan untuk login ke aplikasi Dian Catering.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              Text('Username Baru', style: AppTextStyles.bodyMediumBold),
              const SizedBox(height: 6),
              TextField(
                controller: usernameController,
                autocorrect: false,
                decoration: InputDecoration(
                  prefixText: '@ ',
                  prefixStyle: AppTextStyles.bodyMediumBold.copyWith(color: AppColors.primary),
                  hintText: 'username_baru',
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 24),
              DemoPrimaryButton(
                label: 'Simpan Username',
                isLoading: isSaving,
                onPressed: isSaving
                    ? null
                    : () async {
                        final newUsn = usernameController.text.trim().toLowerCase();
                        if (newUsn.length < 3) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Username minimal 3 karakter.')),
                          );
                          return;
                        }

                        if (newUsn == user.username.toLowerCase()) {
                          Navigator.pop(sheetCtx);
                          return;
                        }

                        setSheetState(() => isSaving = true);
                        try {
                          await ref.read(databaseServiceProvider).changeUsername(
                                user.uid,
                                user.username,
                                newUsn,
                              );
                          await ref.read(authServiceProvider).updateVirtualEmail(newUsn);
                          ref.invalidate(currentUserProfileProvider);

                          if (ctx.mounted) Navigator.pop(sheetCtx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Username berhasil diubah menjadi @$newUsn')),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setSheetState(() => isSaving = false);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(e.toString().replaceAll('Exception: ', '')),
                              ),
                            );
                          }
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== UBAH PASSWORD BOTTOM SHEET ====================
  void _showChangePasswordSheet(BuildContext context, WidgetRef ref) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 28,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Keamanan Akun',
                  style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  'Masukkan password saat ini untuk verifikasi keamanan.',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),

                // Field 1: Password Lama
                Text('Password Saat Ini (Lama)', style: AppTextStyles.bodyMediumBold),
                const SizedBox(height: 6),
                TextField(
                  controller: currentPasswordController,
                  obscureText: obscureCurrent,
                  decoration: InputDecoration(
                    hintText: 'Password lama Anda',
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                    isDense: true,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureCurrent ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      onPressed: () => setSheetState(() => obscureCurrent = !obscureCurrent),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Field 2: Password Baru
                Text('Password Baru', style: AppTextStyles.bodyMediumBold),
                const SizedBox(height: 6),
                TextField(
                  controller: newPasswordController,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    hintText: 'Minimal 6 karakter',
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                    isDense: true,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureNew ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      onPressed: () => setSheetState(() => obscureNew = !obscureNew),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Field 3: Konfirmasi Password Baru
                Text('Konfirmasi Password Baru', style: AppTextStyles.bodyMediumBold),
                const SizedBox(height: 6),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    hintText: 'Ulangi password baru',
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                    isDense: true,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      onPressed: () => setSheetState(() => obscureConfirm = !obscureConfirm),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                DemoPrimaryButton(
                  label: 'Simpan Password Baru',
                  isLoading: isSaving,
                  onPressed: isSaving
                      ? null
                      : () async {
                          final currentPass = currentPasswordController.text;
                          final newPass = newPasswordController.text;
                          final confirmPass = confirmPasswordController.text;

                          if (currentPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Semua field password wajib diisi.')),
                            );
                            return;
                          }

                          setSheetState(() => isSaving = true);
                          try {
                            await ref.read(authServiceProvider).changePassword(
                                  currentPassword: currentPass,
                                  newPassword: newPass,
                                  confirmPassword: confirmPass,
                                );

                            if (ctx.mounted) Navigator.pop(sheetCtx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Password akun berhasil diperbarui!')),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setSheetState(() => isSaving = false);
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString().replaceAll('Exception: ', '')),
                                ),
                              );
                            }
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== DIALOG KONFIRMASI LOGOUT ====================
  void _confirmSignOut(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (dlgContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Keluar dari Akun?',
          style: AppTextStyles.welcome.copyWith(fontSize: 18, color: AppColors.textPrimary),
        ),
        content: Text(
          'Anda harus login kembali untuk memesan katering dan melihat riwayat pesanan.',
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgContext),
            child: Text(
              'Batal',
              style: AppTextStyles.bodyMediumBold.copyWith(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dlgContext);
              await ref.read(authServiceProvider).signOut();
              ref.invalidate(currentUserProfileProvider);
              if (context.mounted) {
                context.go('/auth');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
  }

  // ==================== ADMIN WHATSAPP ACTION SHEET ====================
  void _showAdminSheet(BuildContext context, String studentName, String studentClass) {
    final options = [
      _AdminSheetOption(
        title: 'Konfirmasi Bayar Hutang / Pay Later',
        onTap: () {
          Navigator.pop(context);
          AdminWhatsappService.open(
            purpose: AdminWhatsappPurpose.debtPayment,
            name: studentName,
            kelas: studentClass,
          );
        },
      ),
      _AdminSheetOption(
        title: 'Klaim Alergi / Request Menu Khusus',
        onTap: () {
          Navigator.pop(context);
          AdminWhatsappService.open(
            purpose: AdminWhatsappPurpose.allergyPreference,
            name: studentName,
            kelas: studentClass,
          );
        },
      ),
      _AdminSheetOption(
        title: 'Kendala Pesanan & Bantuan Umum',
        onTap: () {
          Navigator.pop(context);
          AdminWhatsappService.open(
            purpose: AdminWhatsappPurpose.other,
            name: studentName,
            kelas: studentClass,
          );
        },
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Hubungi Admin Katering',
                  style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 14),
                ...options.map(
                  (option) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      tileColor: AppColors.surfaceVariant,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        option.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                      onTap: option.onTap,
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
}

class _AdminSheetOption {
  final String title;
  final VoidCallback onTap;

  const _AdminSheetOption({
    required this.title,
    required this.onTap,
  });
}

// ============================================================================
// WIDGET: PROFILE HEADER CARD (SELARAS DENGAN HOME & HISTORY)
// ============================================================================
class _ProfileHeaderCard extends StatelessWidget {
  final AppUser? user;
  final String displayName;
  final String displayPhone;
  final String displayClassMajor;
  final VoidCallback onEditProfileTap;

  const _ProfileHeaderCard({
    required this.user,
    required this.displayName,
    required this.displayPhone,
    required this.displayClassMajor,
    required this.onEditProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = user?.photoUrl != null && user!.photoUrl!.isNotEmpty;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F261900),
            blurRadius: 24,
            offset: Offset(0, 8),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Color(0x069E003A),
            blurRadius: 10,
            offset: Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Soft warm peach glow halus di sudut kanan atas (selaras _DebtCard Home)
            Positioned(
              top: -45,
              right: -45,
              child: Container(
                width: 190,
                height: 190,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(0x36FFDF9E),
                      Color(0x14FFDF9E),
                      Color(0x00FFDF9E),
                    ],
                    stops: [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar kotak rounded proporsi GoPay (66x66, tanpa ikon kamera)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GestureDetector(
                      onTap: onEditProfileTap,
                      child: Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: hasPhoto
                              ? CachedNetworkImage(
                                  imageUrl: user!.photoUrl!,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => const Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) => const Icon(
                                    Icons.person_rounded,
                                    color: AppColors.inkVariant,
                                    size: 34,
                                  ),
                                )
                              : const Icon(
                                  Icons.person_rounded,
                                  color: AppColors.inkVariant,
                                  size: 34,
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),

                  // Identitas siswa & tautan Edit Profile
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                            height: 1.18,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          displayPhone,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkVariant,
                            height: 1.35,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 1),
                        Text(
                          displayClassMajor,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkVariant,
                            height: 1.35,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: onEditProfileTap,
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              'Edit Profile',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// WIDGETS PENDUKUNG MENU AKSI (SELARAS HOME, ORDER, & HISTORY)
// ============================================================================

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: AppTextStyles.sectionTitle.copyWith(
          fontSize: 18,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class _ProfileActionCard extends StatelessWidget {
  final IconData icon;
  final Color tileColor;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileActionCard({
    required this.icon,
    required this.tileColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.chipBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.subtle,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: tileColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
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
      ),
    );
  }
}

class _RuleInfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _RuleInfoTile({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    height: 1.4,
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
