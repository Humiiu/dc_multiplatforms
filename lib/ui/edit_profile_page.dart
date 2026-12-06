import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../models/user.dart';
import '../providers/user_provider.dart';
import '../services/database_service.dart';
import '../services/image_upload_service.dart';
import 'shared_widgets.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late String _selectedKelas;
  late String _selectedJurusan;
  bool _initialized = false;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _selectedKelas = kelasOptions.first;
    _selectedJurusan = jurusanOptions.first;
  }

  void _syncInitialUser(AppUser? user) {
    if (_initialized || user == null) return;
    _nameController.text = user.name;
    _phoneController.text = user.phone;
    _selectedKelas = kelasOptions.contains(user.kelas.label)
        ? user.kelas.label
        : kelasOptions.first;
    _selectedJurusan = jurusanOptions.contains(user.jurusan.label)
        ? user.jurusan.label
        : jurusanOptions.first;
    _initialized = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile(AppUser? user) async {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil belum aktif. Silakan login terlebih dahulu.'),
        ),
      );
      return;
    }

    final newName = _nameController.text.trim();
    final newPhone = _phoneController.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama lengkap tidak boleh kosong.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(databaseServiceProvider).updateStudentProfile(
            user.uid,
            name: newName,
            kelas: _selectedKelas,
            jurusan: _selectedJurusan,
            phone: newPhone.isNotEmpty ? newPhone : null,
          );
      ref.invalidate(currentUserProfileProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data profil berhasil diperbarui!')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    }
  }

  void _showPhotoActionSheet(AppUser? user) {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto profil hanya dapat diubah saat akun aktif.'),
        ),
      );
      return;
    }

    final hasPhoto = user.photoUrl != null && user.photoUrl!.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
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
              const SizedBox(height: 14),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  'Ambil dari Kamera',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                subtitle: Text(
                  'Gunakan kamera ponsel untuk foto baru',
                  style: AppTextStyles.caption,
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await _pickAndUploadImage(user.uid, ImageSource.camera);
                },
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  'Pilih dari Galeri',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                subtitle: Text(
                  'Pilih foto yang sudah ada di perangkat',
                  style: AppTextStyles.caption,
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await _pickAndUploadImage(user.uid, ImageSource.gallery);
                },
              ),
              if (hasPhoto)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                  title: Text(
                    'Hapus Foto Profil',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                  subtitle: Text(
                    'Kembalikan ke ikon profil bawaan',
                    style: AppTextStyles.caption,
                  ),
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    await _deleteProfilePhoto(user.uid);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndUploadImage(String uid, ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isUploadingPhoto = true);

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
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  Future<void> _deleteProfilePhoto(String uid) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isUploadingPhoto = true);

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
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  InputDecoration _fieldDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: AppColors.surfaceVariant,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border, width: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProfileProvider).value;
    _syncInitialUser(user);

    final hasPhoto = user?.photoUrl != null && user!.photoUrl!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const DemoTopBar(title: 'Edit Profile', showBack: true),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  // ==================== FOTO PROFIL ====================
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _isUploadingPhoto
                              ? null
                              : () => _showPhotoActionSheet(user),
                          child: Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: AppShadows.cardShadow,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (hasPhoto)
                                    CachedNetworkImage(
                                      imageUrl: user.photoUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          const Center(
                                        child: SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) =>
                                          const Icon(
                                        Icons.person_rounded,
                                        color: AppColors.inkVariant,
                                        size: 52,
                                      ),
                                    )
                                  else
                                    const Icon(
                                      Icons.person_rounded,
                                      color: AppColors.inkVariant,
                                      size: 52,
                                    ),
                                  if (_isUploadingPhoto)
                                    Container(
                                      color:
                                          Colors.black.withValues(alpha: 0.35),
                                      alignment: Alignment.center,
                                      child: const SizedBox(
                                        width: 26,
                                        height: 26,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: _isUploadingPhoto
                              ? null
                              : () => _showPhotoActionSheet(user),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.camera_alt_outlined,
                                  size: 17,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _isUploadingPhoto
                                      ? 'Mengunggah foto...'
                                      : 'Ubah foto profil',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ==================== FORM DATA SISWA ====================
                  Text(
                    'Data Siswa',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 19,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppShadows.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Nama Lengkap
                        Text(
                          'Nama Lengkap',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          style: AppTextStyles.bodyMedium,
                          decoration: _fieldDecoration(
                            hintText: 'Masukkan nama lengkap',
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Kelas & Jurusan
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kelas',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedKelas,
                                    style: AppTextStyles.bodyMedium,
                                    items: kelasOptions
                                        .map(
                                          (k) => DropdownMenuItem(
                                            value: k,
                                            child: Text(k),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedKelas = val);
                                      }
                                    },
                                    decoration: _fieldDecoration(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Jurusan',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedJurusan,
                                    style: AppTextStyles.bodyMedium,
                                    items: jurusanOptions
                                        .map(
                                          (j) => DropdownMenuItem(
                                            value: j,
                                            child: Text(j),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedJurusan = val);
                                      }
                                    },
                                    decoration: _fieldDecoration(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Nomor WhatsApp
                        Text(
                          'Nomor WhatsApp',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          style: AppTextStyles.bodyMedium,
                          decoration: _fieldDecoration(
                            hintText: '08xxxxxxxxxx',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ==================== SIMPAN ====================
                  DemoPrimaryButton(
                    label: 'Simpan Perubahan',
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : () => _saveProfile(user),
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
