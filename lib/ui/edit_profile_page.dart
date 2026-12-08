import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants.dart';
import '../core/motion.dart';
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
        const SnackBar(content: Text('Profil berhasil diperbarui!')),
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
      useRootNavigator: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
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
              const SizedBox(height: 18),
              Text(
                'Foto Profil',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              _PhotoOptionRow(
                icon: Icons.camera_alt_outlined,
                label: 'Ambil dari kamera',
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await _pickAndUploadImage(user.uid, ImageSource.camera);
                },
              ),
              const Divider(height: 1, color: AppColors.divider),
              _PhotoOptionRow(
                icon: Icons.photo_library_outlined,
                label: 'Pilih dari galeri',
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await _pickAndUploadImage(user.uid, ImageSource.gallery);
                },
              ),
              if (hasPhoto) ...[
                const Divider(height: 1, color: AppColors.divider),
                _PhotoOptionRow(
                  icon: Icons.delete_outline_rounded,
                  label: 'Hapus foto profil',
                  color: AppColors.error,
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    await _deleteProfilePhoto(user.uid);
                  },
                ),
              ],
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

  InputDecoration _underlineDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTextStyles.inputHint,
      filled: false,
      fillColor: Colors.transparent,
      isDense: true,
      contentPadding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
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
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                children: [
                  // ==================== FOTO PROFIL (HERO DARI PROFILE) ====================
                  Center(
                    child: Column(
                      children: [
                        AppPressScale(
                          enabled: !_isUploadingPhoto,
                          pressedScale: 0.96,
                          child: GestureDetector(
                            onTap: _isUploadingPhoto
                                ? null
                                : () => _showPhotoActionSheet(user),
                            child: Hero(
                              tag: AppMotion.profileAvatarHeroTag,
                              child: Material(
                                color: Colors.transparent,
                                child: Container(
                                  width: 96,
                                  height: 96,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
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
                                                width: 22,
                                                height: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ),
                                            errorWidget:
                                                (context, url, error) =>
                                                    const Icon(
                                              Icons.person_rounded,
                                              color: AppColors.inkVariant,
                                              size: 46,
                                            ),
                                          )
                                        else
                                          const Icon(
                                            Icons.person_rounded,
                                            color: AppColors.inkVariant,
                                            size: 46,
                                          ),
                                        if (_isUploadingPhoto)
                                          Container(
                                            color: Colors.black
                                                .withValues(alpha: 0.35),
                                            alignment: Alignment.center,
                                            child: const SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: _isUploadingPhoto
                              ? null
                              : () => _showPhotoActionSheet(user),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: Text(
                              _isUploadingPhoto
                                  ? 'Mengunggah foto...'
                                  : 'Ubah foto',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ==================== FORM UNDERLINE ALA LOGIN/REGIS ====================
                  const _FieldLabel('Fullname'),
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    style: AppTextStyles.inputText,
                    decoration: _underlineDecoration(hintText: 'Nama lengkap'),
                  ),
                  const SizedBox(height: 22),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FieldLabel('Class'),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedKelas,
                              isExpanded: true,
                              dropdownColor: AppColors.background,
                              icon: const Icon(
                                Icons.keyboard_arrow_down,
                                color: AppColors.textSecondary,
                              ),
                              style: AppTextStyles.inputText,
                              items: kelasOptions
                                  .map(
                                    (k) => DropdownMenuItem(
                                      value: k,
                                      child: Text(
                                        k,
                                        style: AppTextStyles.inputText,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedKelas = val);
                                }
                              },
                              decoration: _underlineDecoration(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FieldLabel('Major'),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedJurusan,
                              isExpanded: true,
                              dropdownColor: AppColors.background,
                              icon: const Icon(
                                Icons.keyboard_arrow_down,
                                color: AppColors.textSecondary,
                              ),
                              style: AppTextStyles.inputText,
                              items: jurusanOptions
                                  .map(
                                    (j) => DropdownMenuItem(
                                      value: j,
                                      child: Text(
                                        j,
                                        style: AppTextStyles.inputText,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedJurusan = val);
                                }
                              },
                              decoration: _underlineDecoration(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  const _FieldLabel('No Telp / WhatsApp'),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: AppTextStyles.inputText,
                    decoration: _underlineDecoration(hintText: '08xxxxxxxxxx'),
                  ),
                  const SizedBox(height: 36),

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

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.inkVariant,
      ),
    );
  }
}

class _PhotoOptionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _PhotoOptionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.ink;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Row(
            children: [
              Icon(icon, size: 20, color: color ?? AppColors.primary),
              const SizedBox(width: 14),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
