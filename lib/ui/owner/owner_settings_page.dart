import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme.dart';
import '../../models/owner_models.dart';
import '../../providers/admin_provider.dart';
import '../../services/database_service.dart';
import 'owner_metrics.dart';

/// Halaman Pengaturan Bisnis & Keamanan Owner (`/owner/settings`).
class OwnerSettingsPage extends ConsumerStatefulWidget {
  const OwnerSettingsPage({super.key});

  @override
  ConsumerState<OwnerSettingsPage> createState() => _OwnerSettingsPageState();
}

class _OwnerSettingsPageState extends ConsumerState<OwnerSettingsPage> {
  final _waCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _limitCtrl = TextEditingController();
  final _cutoffCtrl = TextEditingController();
  final _autoLockCtrl = TextEditingController();

  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscurePass = true;

  bool _hydrated = false;
  bool _savingBusiness = false;
  bool _savingLock = false;

  @override
  void dispose() {
    _waCtrl.dispose();
    _priceCtrl.dispose();
    _limitCtrl.dispose();
    _cutoffCtrl.dispose();
    _autoLockCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  void _hydrateFrom(BusinessSettings settings) {
    if (_hydrated) return;
    _hydrated = true;
    _waCtrl.text = settings.adminWhatsApp;
    _priceCtrl.text = settings.pricePerBox.toString();
    _limitCtrl.text = settings.maxPayLaterLimit.toString();
    _cutoffCtrl.text = settings.cutoffTime;
    _autoLockCtrl.text = settings.autoLockMinutes.toString();
  }

  Future<void> _saveBusinessSettings() async {
    final wa = _waCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final price =
        int.tryParse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final limit =
        int.tryParse(_limitCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final cutoff = _cutoffCtrl.text.trim();
    final autoLock = int.tryParse(_autoLockCtrl.text.trim()) ?? 5;

    if (wa.length < 9) {
      _showSnack('Nomor WhatsApp Admin tidak valid.');
      return;
    }
    if (price < 1000 || limit < 10000) {
      _showSnack('Harga per box atau plafon Pay Later tidak valid.');
      return;
    }

    setState(() => _savingBusiness = true);
    try {
      final updated = BusinessSettings(
        adminWhatsApp: wa,
        pricePerBox: price,
        maxPayLaterLimit: limit,
        cutoffTime: cutoff.isNotEmpty ? cutoff : '21:30',
        autoLockMinutes: autoLock.clamp(1, 60),
      );
      await ref.read(databaseServiceProvider).saveBusinessSettings(updated);
      await recordAdminAuditLog(
        ref,
        action: 'settings_updated',
        category: 'pengaturan',
        summary:
            'Perbarui pengaturan bisnis (WA: $wa, harga Rp $price, plafon Rp $limit, cut-off ${updated.cutoffTime} WIB)',
      );
      if (!mounted) return;
      _showSnack('Pengaturan bisnis berhasil disimpan.');
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal menyimpan pengaturan: $e');
    } finally {
      if (mounted) setState(() => _savingBusiness = false);
    }
  }

  Future<void> _enableOrUpdateLock() async {
    final pass = _newPassCtrl.text.trim();
    final confirm = _confirmPassCtrl.text.trim();
    if (pass.length < 4) {
      _showSnack('Password layar Owner minimal 4 karakter.');
      return;
    }
    if (pass != confirm) {
      _showSnack('Konfirmasi password tidak cocok.');
      return;
    }

    setState(() => _savingLock = true);
    try {
      final config = OwnerLockConfig(
        enabled: true,
        passwordHash: hashOwnerPassword(pass),
      );
      await ref.read(databaseServiceProvider).saveOwnerLockConfig(config);
      await recordAdminAuditLog(
        ref,
        action: 'owner_lock_updated',
        category: 'pengaturan',
        summary: 'Mengaktifkan / memperbarui password kunci layar Ruang Owner',
      );
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();
      if (!mounted) return;
      _showSnack('Kunci layar privasi Owner aktif.');
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal menyimpan password kunci layar: $e');
    } finally {
      if (mounted) setState(() => _savingLock = false);
    }
  }

  Future<void> _disableLock() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Nonaktifkan kunci layar Owner?',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Auto-lock layar privasi akan dimatikan. Ruang Owner tetap aman karena hanya akun ber-role Super Owner yang bisa membukanya.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppColors.inkVariant,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _savingLock = true);
    try {
      await ref
          .read(databaseServiceProvider)
          .saveOwnerLockConfig(const OwnerLockConfig(enabled: false));
      await recordAdminAuditLog(
        ref,
        action: 'owner_lock_disabled',
        category: 'pengaturan',
        summary: 'Menonaktifkan kunci layar privasi Ruang Owner',
      );
      if (!mounted) return;
      _showSnack('Kunci layar privasi Owner dinonaktifkan.');
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal menonaktifkan kunci layar: $e');
    } finally {
      if (mounted) setState(() => _savingLock = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(businessSettingsProvider);
    final lockAsync = ref.watch(ownerLockConfigProvider);

    if (settingsAsync.hasValue) {
      _hydrateFrom(settingsAsync.value!);
    }

    final lockConfig = lockAsync.asData?.value ?? const OwnerLockConfig();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          final horizontalPad = constraints.maxWidth >= 700 ? 36.0 : 20.0;

          final businessCard = _buildBusinessCard();
          final securityCard = _buildSecurityCard(lockConfig);

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: 28,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Pengaturan bisnis & keamanan',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelola konfigurasi operasional Dian Catering dan proteksi layar Ruang Owner.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        color: AppColors.inkVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: businessCard),
                          const SizedBox(width: 24),
                          Expanded(flex: 5, child: securityCard),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          businessCard,
                          const SizedBox(height: 20),
                          securityCard,
                        ],
                      ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBusinessCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Operasional katering',
            style: GoogleFonts.playfairDisplay(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Parameter utama pemesanan dan kontak konfirmasi WhatsApp.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppColors.inkVariant,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _waCtrl,
            enabled: !_savingBusiness,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor WhatsApp Admin (format 62...)',
              hintText: '628999107194',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _priceCtrl,
                  enabled: !_savingBusiness,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga per box (Rp)',
                    hintText: '20000',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _limitCtrl,
                  enabled: !_savingBusiness,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Plafon Pay Later (Rp)',
                    hintText: '100000',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cutoffCtrl,
                  enabled: !_savingBusiness,
                  decoration: const InputDecoration(
                    labelText: 'Jam cut-off malam (WIB)',
                    hintText: '21:30',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _autoLockCtrl,
                  enabled: !_savingBusiness,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Auto-lock Owner (menit)',
                    hintText: '5',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _savingBusiness ? null : _saveBusinessSettings,
              child: _savingBusiness
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan pengaturan'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard(OwnerLockConfig lockConfig) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kunci layar privasi',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: lockConfig.isConfigured
                      ? AppColors.successSoft
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  lockConfig.isConfigured ? 'Aktif' : 'Nonaktif',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: lockConfig.isConfigured
                        ? const Color(0xFF15803D)
                        : AppColors.inkVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Opsional: kunci otomatis Ruang Owner saat tidak aktif agar laporan omzet tetap privat jika perangkat ditinggal sebentar.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppColors.inkVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _newPassCtrl,
            enabled: !_savingLock,
            obscureText: _obscurePass,
            decoration: InputDecoration(
              filled: false,
              labelText: lockConfig.isConfigured
                  ? 'Password layar baru'
                  : 'Buat password layar Owner',
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.border, width: 1.2),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary, width: 1.8),
              ),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscurePass = !_obscurePass),
                icon: Icon(
                  _obscurePass
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                  color: AppColors.inkVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _confirmPassCtrl,
            enabled: !_savingLock,
            obscureText: _obscurePass,
            decoration: const InputDecoration(
              filled: false,
              labelText: 'Konfirmasi password layar',
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.border, width: 1.2),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary, width: 1.8),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              if (lockConfig.isConfigured)
                TextButton(
                  onPressed: _savingLock ? null : _disableLock,
                  child: const Text('Nonaktifkan'),
                ),
              FilledButton(
                onPressed: _savingLock ? null : _enableOrUpdateLock,
                child: _savingLock
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        lockConfig.isConfigured
                            ? 'Perbarui password'
                            : 'Aktifkan kunci layar',
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
