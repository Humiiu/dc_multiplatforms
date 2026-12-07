import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../models/user.dart';
import '../providers/user_provider.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import 'shared_widgets.dart';

class ChangeUsernamePage extends ConsumerStatefulWidget {
  const ChangeUsernamePage({super.key});

  @override
  ConsumerState<ChangeUsernamePage> createState() => _ChangeUsernamePageState();
}

class _ChangeUsernamePageState extends ConsumerState<ChangeUsernamePage> {
  late final TextEditingController _usernameController;
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
  }

  void _syncInitialUser(AppUser? user) {
    if (_initialized || user == null) return;
    _usernameController.text = user.username;
    _initialized = true;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _saveUsername(AppUser? user) async {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil belum aktif. Silakan login terlebih dahulu.'),
        ),
      );
      return;
    }

    final newUsn = _usernameController.text.trim().toLowerCase();
    if (newUsn.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Username minimal 3 karakter.')),
      );
      return;
    }

    if (newUsn == user.username.toLowerCase()) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(databaseServiceProvider).changeUsername(
            user.uid,
            user.username,
            newUsn,
          );
      await ref.read(authServiceProvider).updateVirtualEmail(newUsn);
      ref.invalidate(currentUserProfileProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Username berhasil diganti jadi @$newUsn')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProfileProvider).value;
    _syncInitialUser(user);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const DemoTopBar(title: 'Username', showBack: true),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                children: [
                  Text(
                    'Dipakai buat login ke akun Dian Catering kamu.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.inkVariant,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Username',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkVariant,
                    ),
                  ),
                  TextField(
                    controller: _usernameController,
                    autocorrect: false,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (!_isSaving) _saveUsername(user);
                    },
                    style: AppTextStyles.inputText,
                    decoration: InputDecoration(
                      prefixText: '@',
                      prefixStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                      hintText: 'username_baru',
                      hintStyle: AppTextStyles.inputHint,
                      filled: false,
                      fillColor: Colors.transparent,
                      isDense: true,
                      contentPadding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
                      enabledBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide:
                            BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Minimal 3 karakter, huruf kecil tanpa spasi.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 36),
                  DemoPrimaryButton(
                    label: 'Simpan Username',
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : () => _saveUsername(user),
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
