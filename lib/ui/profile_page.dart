import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/motion.dart';
import '../core/theme.dart';
import '../models/user.dart';
import '../providers/user_provider.dart';
import '../services/auth_service.dart';
import 'catering_sheets.dart';
import 'main_shell.dart';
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

    final isDesktop =
        MediaQuery.sizeOf(context).width >= kMemberDesktopBreakpoint;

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
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 820 : double.infinity,
              ),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  isDesktop ? 32 : 20,
                  isDesktop ? 28 : 8,
                  isDesktop ? 32 : 20,
                  32,
                ),
                children: [
                  if (!isDesktop) ...[
                    // ==================== TOP BAR KONSISTEN ====================
                    const DemoTopBar(),
                    const SizedBox(height: 8),
                  ],

                  Text(
                    'Profile',
                    style: AppTextStyles.welcome,
                  ),
              const SizedBox(height: 16),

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
                onTap: () => context.push('/change-username'),
              ),
              const SizedBox(height: 10),
              _ProfileActionCard(
                icon: Icons.lock_outline_rounded,
                tileColor: AppColors.gold,
                iconColor: AppColors.ink,
                title: 'Ubah Password',
                subtitle: 'Ganti password akun kamu',
                onTap: () => context.push('/change-password'),
              ),
              const SizedBox(height: 22),

              // ==================== SECTION 2: SUPPORT ====================
              const _SectionTitle(title: 'Support'),
              _ProfileActionCard(
                icon: Icons.schedule_rounded,
                tileColor: AppColors.tertiaryContainer,
                iconColor: AppColors.tertiary,
                title: 'Info Katering',
                subtitle: 'Jadwal antar & batas order',
                onTap: () => showCateringInfoSheet(
                  context,
                  userName: displayName,
                  userClass: displayClass,
                ),
              ),
              const SizedBox(height: 10),
              _ProfileActionCard(
                icon: Icons.headset_mic_outlined,
                tileColor: AppColors.primary,
                iconColor: Colors.white,
                title: 'Hubungi Admin',
                subtitle: 'Chat admin via WhatsApp',
                onTap: () => showContactAdminSheet(
                  context,
                  userName: displayName,
                  userClass: displayClass,
                ),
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
                  // Hero tag menyambung ke EditProfilePage agar meluncur ke tengah
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: AppPressScale(
                      pressedScale: 0.96,
                      child: GestureDetector(
                        onTap: onEditProfileTap,
                        child: Hero(
                          tag: AppMotion.profileAvatarHeroTag,
                          child: Material(
                            color: Colors.transparent,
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
    return AppPressScale(
      pressedScale: 0.985,
      child: Container(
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
      ),
    );
  }
}
