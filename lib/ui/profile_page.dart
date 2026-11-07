import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../models/user.dart';
import '../providers/user_provider.dart';
import '../services/admin_whatsapp_service.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/image_upload_service.dart';
import 'shared_widgets.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProfileProvider);
    final user = userAsync.value;

    final displayName = (user != null && user.name.isNotEmpty) ? user.name : 'Humiiu';
    final displayUsername = (user != null && user.username.isNotEmpty) ? '@${user.username}' : '@humiiu';
    final displayClass = user != null ? 'Kelas ${user.kelas.label}' : 'Kelas XII';
    final displayMajor = user != null ? 'Jurusan ${user.jurusan.label}' : 'Jurusan MIPA';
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
            children: [
              // ==================== JUDUL HALAMAN ====================
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 18, top: 4),
                child: Text(
                  'Profil Siswa',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.4,
                  ),
                ),
              ),

              // ==================== HEADER KARTU PROFIL UTAMA ====================
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFEFE6DC), width: 1),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x06000000),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Avatar dengan badge pensil
                          GestureDetector(
                            onTap: () => _showPhotoActionSheet(context, ref, user),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 74,
                                  height: 74,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: const Color(0xFFE8DADA), width: 1.5),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                                        ? CachedNetworkImage(
                                            imageUrl: user.photoUrl!,
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) => const Center(
                                              child: SizedBox(
                                                width: 22,
                                                height: 22,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ),
                                            errorWidget: (context, url, error) => const Icon(
                                              Icons.person_rounded,
                                              color: AppColors.textSecondary,
                                              size: 42,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.person_rounded,
                                            color: AppColors.textSecondary,
                                            size: 42,
                                          ),
                                  ),
                                ),
                                Positioned(
                                  right: -3,
                                  bottom: -3,
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x28000000),
                                          blurRadius: 4,
                                          offset: Offset(0, 1.5),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.edit_rounded,
                                      color: Colors.white,
                                      size: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),

                          // Identitas Teks
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  displayUsername,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFBF4EC),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFEFE2D4)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.school_outlined,
                                        size: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          '$displayClass  •  $displayMajor',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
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
                    const Divider(height: 1, color: Color(0xFFF3ECE4)),
                    InkWell(
                      onTap: () => _showEditStudentProfileSheet(context, ref, user),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.edit_note_rounded,
                              size: 17,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Edit Data Siswa & Kontak',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ==================== SECTION 1: INFORMASI SISWA ====================
              const _SectionHeader(title: 'INFORMASI SISWA'),
              _GroupContainer(
                children: [
                  _GroupRow(
                    icon: Icons.person_outline_rounded,
                    title: 'Nama Lengkap',
                    trailing: Text(
                      displayName,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const _GroupDivider(),
                  _GroupRow(
                    icon: Icons.school_outlined,
                    title: 'Kelas & Jurusan',
                    trailing: Text(
                      '$displayClass • $displayMajor',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const _GroupDivider(),
                  _GroupRow(
                    icon: Icons.phone_iphone_rounded,
                    title: 'Nomor WhatsApp',
                    trailing: Text(
                      displayPhone,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),

              // ==================== SECTION 2: AKUN & KEAMANAN ====================
              const _SectionHeader(title: 'AKUN & KEAMANAN'),
              _GroupContainer(
                children: [
                  _GroupRow(
                    icon: Icons.alternate_email_rounded,
                    title: 'Username Akun',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          displayUsername,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                    onTap: () => _showChangeUsernameSheet(context, ref, user),
                  ),
                  const _GroupDivider(),
                  _GroupRow(
                    icon: Icons.lock_outline_rounded,
                    title: 'Kata Sandi (Password)',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Ubah',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                    onTap: () => _showChangePasswordSheet(context, ref),
                  ),
                ],
              ),

              // ==================== SECTION 3: LAYANAN & BANTUAN ====================
              const _SectionHeader(title: 'LAYANAN & BANTUAN'),
              _GroupContainer(
                children: [
                  _GroupRow(
                    icon: Icons.headset_mic_outlined,
                    title: 'Hubungi Admin Katering',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'WhatsApp',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF2E7D32),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                    onTap: () => _showAdminSheet(context, displayName, displayClass),
                  ),
                  const _GroupDivider(),
                  _GroupRow(
                    icon: Icons.schedule_rounded,
                    title: 'Ketentuan & Jam Katering',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Maks 21:30 WIB',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                    onTap: () => _showCateringRulesSheet(context),
                  ),
                ],
              ),

              // ==================== SECTION 4: KELUAR AKUN ====================
              const SizedBox(height: 20),
              _GroupContainer(
                children: [
                  _GroupRow(
                    icon: Icons.logout_rounded,
                    iconColor: AppColors.error,
                    iconBgColor: AppColors.error.withValues(alpha: 0.08),
                    title: 'Keluar dari Akun',
                    titleColor: AppColors.error,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.error.withValues(alpha: 0.4),
                    ),
                    onTap: () => _confirmSignOut(context, ref),
                  ),
                ],
              ),

              // Footnote Versi Aplikasi
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Dian Catering v1.0.0 • SMK Telkom',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary.withValues(alpha: 0.6),
                  ),
                ),
              ),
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
              _RuleInfoTile(
                icon: Icons.access_time_filled_rounded,
                title: 'Batas Cut-off Malam',
                description: 'Pemesanan untuk esok hari ditutup tepat pukul 21:30 WIB setiap malam.',
              ),
              const SizedBox(height: 12),
              _RuleInfoTile(
                icon: Icons.lunch_dining_rounded,
                title: 'Pengiriman ke Sekolah',
                description: 'Katering diantar setiap hari Senin–Jumat pukul 11:30–12:00 WIB (jam istirahat).',
              ),
              const SizedBox(height: 12),
              _RuleInfoTile(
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

  // ==================== PFP BOTTOM SHEET ====================
  void _showPhotoActionSheet(BuildContext context, WidgetRef ref, AppUser? user) {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil hanya dapat diubah saat akun aktif.')),
      );
      return;
    }

    final hasPhoto = user.photoUrl != null && user.photoUrl!.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Foto Profil',
                style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                ),
                title: Text('Ambil Foto Langsung (Kamera)', style: AppTextStyles.bodyMediumBold),
                subtitle: Text('Gunakan kamera ponsel untuk foto baru', style: AppTextStyles.caption),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await _pickAndUploadImage(context, ref, user.uid, ImageSource.camera);
                },
              ),
              const SizedBox(height: 4),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                ),
                title: Text('Pilih dari Galeri', style: AppTextStyles.bodyMediumBold),
                subtitle: Text('Pilih foto yang sudah ada di perangkat', style: AppTextStyles.caption),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await _pickAndUploadImage(context, ref, user.uid, ImageSource.gallery);
                },
              ),
              if (hasPhoto) ...[
                const SizedBox(height: 4),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  ),
                  title: Text(
                    'Hapus Foto Profil',
                    style: AppTextStyles.bodyMediumBold.copyWith(color: AppColors.error),
                  ),
                  subtitle: Text('Kembalikan ke ikon profil bawaan', style: AppTextStyles.caption),
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    await _deleteProfilePhoto(context, ref, user.uid);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndUploadImage(
    BuildContext context,
    WidgetRef ref,
    String uid,
    ImageSource source,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Mengunggah foto profil...'),
        duration: Duration(seconds: 2),
      ),
    );

    try {
      final uploadService = ref.read(imageUploadServiceProvider);
      final downloadUrl = await uploadService.pickAndUpload(source);
      if (downloadUrl == null) return;

      await ref.read(databaseServiceProvider).setProfilePhoto(uid, downloadUrl);
      ref.invalidate(currentUserProfileProvider);

      messenger.showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui!')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal memperbarui foto profil: $e')),
      );
    }
  }

  Future<void> _deleteProfilePhoto(BuildContext context, WidgetRef ref, String uid) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(imageUploadServiceProvider).deleteProfilePhoto(uid);
      await ref.read(databaseServiceProvider).removeProfilePhoto(uid);
      ref.invalidate(currentUserProfileProvider);

      messenger.showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil dihapus')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menghapus foto profil: $e')),
      );
    }
  }

  // ==================== EDIT DATA SISWA BOTTOM SHEET ====================
  void _showEditStudentProfileSheet(BuildContext context, WidgetRef ref, AppUser? user) {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil belum aktif. Silakan login terlebih dahulu.')),
      );
      return;
    }

    final nameController = TextEditingController(text: user.name);
    final phoneController = TextEditingController(text: user.phone);
    String selectedKelas = user.kelas.label;
    String selectedJurusan = user.jurusan.label;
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
                  'Edit Data Siswa & Kontak',
                  style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  'Perbarui nama lengkap, kelas, jurusan, atau nomor WhatsApp Anda.',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),

                // Nama Lengkap
                Text('Nama Lengkap', style: AppTextStyles.bodyMediumBold),
                const SizedBox(height: 6),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    hintText: 'Nama lengkap Anda',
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
                const SizedBox(height: 16),

                // Row Kelas & Jurusan
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Kelas', style: AppTextStyles.bodyMediumBold),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: selectedKelas,
                            items: kelasOptions.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                            onChanged: (val) {
                              if (val != null) setSheetState(() => selectedKelas = val);
                            },
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceVariant,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: AppColors.border),
                              ),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Jurusan', style: AppTextStyles.bodyMediumBold),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: selectedJurusan,
                            items: jurusanOptions.map((j) => DropdownMenuItem(value: j, child: Text(j))).toList(),
                            onChanged: (val) {
                              if (val != null) setSheetState(() => selectedJurusan = val);
                            },
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceVariant,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: AppColors.border),
                              ),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Nomor WhatsApp
                Text('Nomor WhatsApp', style: AppTextStyles.bodyMediumBold),
                const SizedBox(height: 6),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: '08xxxxxxxxxx',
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
                  label: 'Simpan Perubahan',
                  isLoading: isSaving,
                  onPressed: isSaving
                      ? null
                      : () async {
                          final newName = nameController.text.trim();
                          final newPhone = phoneController.text.trim();
                          if (newName.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Nama lengkap tidak boleh kosong.')),
                            );
                            return;
                          }

                          setSheetState(() => isSaving = true);
                          try {
                            await ref.read(databaseServiceProvider).updateStudentProfile(
                                  user.uid,
                                  name: newName,
                                  kelas: selectedKelas,
                                  jurusan: selectedJurusan,
                                  phone: newPhone.isNotEmpty ? newPhone : null,
                                );
                            ref.invalidate(currentUserProfileProvider);

                            if (ctx.mounted) Navigator.pop(sheetCtx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Data profil berhasil diperbarui!')),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setSheetState(() => isSaving = false);
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text('Gagal menyimpan: $e')),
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

// ==================== ATOM WIDGETS DESAIN GROUPED MINIMALIST ====================

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 22),
      child: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _GroupContainer extends StatelessWidget {
  final List<Widget> children;
  const _GroupContainer({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEFE6DC), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: children,
        ),
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final Color? iconBgColor;
  final String title;
  final Color? titleColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _GroupRow({
    required this.icon,
    this.iconColor,
    this.iconBgColor,
    required this.title,
    this.titleColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? AppColors.primary;
    final effectiveIconBgColor = iconBgColor ?? AppColors.primary.withValues(alpha: 0.08);

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: effectiveIconBgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: effectiveIconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: titleColor ?? AppColors.textPrimary,
              ),
            ),
          ),
          if (trailing != null) trailing!,
          if (onTap != null && trailing == null)
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textSecondary,
            ),
        ],
      ),
    );

    if (onTap == null) {
      return content;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: content,
      ),
    );
  }
}

class _GroupDivider extends StatelessWidget {
  const _GroupDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 56,
      endIndent: 16,
      color: Color(0xFFF3ECE4),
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
