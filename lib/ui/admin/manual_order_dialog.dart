import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants.dart';
import '../../core/order_validator.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../models/user.dart';
import '../../providers/admin_provider.dart';
import '../../services/database_service.dart';
import 'admin_metrics.dart';

/// Dialog untuk mencatat pesanan manual (siswa pesan lewat WA / tunai di dapur).
Future<bool?> showManualOrderDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (context) => const _ManualOrderDialog(),
  );
}

class _ManualOrderDialog extends ConsumerStatefulWidget {
  const _ManualOrderDialog();

  @override
  ConsumerState<_ManualOrderDialog> createState() => _ManualOrderDialogState();
}

class _ManualOrderDialogState extends ConsumerState<_ManualOrderDialog> {
  bool _useRegisteredStudent = true;
  AppUser? _selectedUser;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _selectedKelas = 'XII';
  String _selectedJurusan = 'RPL';

  final Set<String> _selectedDays = {'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat'};
  String _paymentType = 'Tunai'; // 'Tunai', 'QRIS', 'Pay Later'

  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  int get _totalAmount => OrderValidator.calculateTotal(_selectedDays.length);

  void _toggleDay(String day) {
    setState(() {
      _errorText = null;
      if (_selectedDays.contains(day)) {
        _selectedDays.remove(day);
      } else {
        _selectedDays.add(day);
      }
    });
  }

  void _toggleAllDays() {
    setState(() {
      _errorText = null;
      if (_selectedDays.length == hariKerja.length) {
        _selectedDays.clear();
      } else {
        _selectedDays
          ..clear()
          ..addAll(hariKerja);
      }
    });
  }

  Future<void> _submit() async {
    if (_selectedDays.isEmpty) {
      setState(() => _errorText = 'Pilih minimal 1 hari katering.');
      return;
    }

    String userId = '';
    String userName = '';
    String userPhone = '';
    String userClass = _selectedKelas;
    String userMajor = _selectedJurusan;

    if (_useRegisteredStudent) {
      if (_selectedUser == null) {
        setState(() => _errorText = 'Pilih siswa terdaftar atau ubah ke input manual.');
        return;
      }
      userId = _selectedUser!.uid;
      userName = _selectedUser!.name.isNotEmpty
          ? _selectedUser!.name
          : _selectedUser!.username;
      userPhone = _selectedUser!.phone;
      userClass = _selectedUser!.kelas.label;
      userMajor = _selectedUser!.jurusan.label;
    } else {
      userName = _nameCtrl.text.trim();
      userPhone = _phoneCtrl.text.trim();
      if (userName.isEmpty) {
        setState(() => _errorText = 'Nama siswa wajib diisi.');
        return;
      }
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final db = ref.read(databaseServiceProvider);
      final isPayLater = _paymentType == 'Pay Later';
      final orderedDays =
          hariKerja.where((d) => _selectedDays.contains(d)).toList();

      if (isPayLater && userId.isNotEmpty) {
        final currentDebt = await db.getUserDebt(userId);
        if (!OrderValidator.canUsePayLater(
          currentDebt: currentDebt,
          newOrderAmount: _totalAmount,
        )) {
          setState(() {
            _submitting = false;
            _errorText =
                'Plafon Pay Later siswa ini melebihi Rp 100.000 (hutang saat ini ${formatRupiah(currentDebt)}).';
          });
          return;
        }
      }

      final now = DateTime.now();
      final order = Order(
        id: '',
        userId: userId,
        userName: userName,
        userPhone: userPhone,
        userClass: userClass,
        userMajor: userMajor,
        week: currentWeekLabel(now),
        date: formatOrderDateStamp(now),
        days: orderedDays,
        amount: _totalAmount,
        payment: _paymentType,
        isPaid: !isPayLater,
        // Pesanan manual langsung dikonfirmasi oleh admin (bukan pending ACC).
        status: 'confirmed',
        createdAt: now,
        dueDate: isPayLater ? now.add(const Duration(days: 7)) : null,
        paidAt: !isPayLater ? now : null,
      );

      final key = await db.createOrder(order);
      await recordAdminAuditLog(
        ref,
        action: 'order_manual',
        category: 'pesanan',
        summary:
            'Catat pesanan manual $userName ($userClass $userMajor · '
            '${summarizeOrderDays(orderedDays)} · ${formatRupiah(_totalAmount)} · $_paymentType)',
        targetId: key,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = 'Gagal menyimpan pesanan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    final students = (usersAsync.asData?.value ?? const <AppUser>[])
        .where((u) => u.role == UserRole.user)
        .toList();

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catat pesanan manual',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Untuk siswa yang memesan lewat WhatsApp atau tunai di dapur.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: AppColors.inkVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.inkVariant),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Mode pilih siswa terdaftar vs manual
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SegmentChip(
                        label: 'Siswa terdaftar',
                        selected: _useRegisteredStudent,
                        onTap: () => setState(() {
                          _useRegisteredStudent = true;
                          _errorText = null;
                        }),
                      ),
                    ),
                    Expanded(
                      child: _SegmentChip(
                        label: 'Input manual',
                        selected: !_useRegisteredStudent,
                        onTap: () => setState(() {
                          _useRegisteredStudent = false;
                          _errorText = null;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_useRegisteredStudent) ...[
                Text(
                  'Pilih siswa',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<AppUser>(
                  initialValue: students.contains(_selectedUser) ? _selectedUser : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: students.isEmpty
                        ? 'Belum ada akun siswa terdaftar'
                        : 'Pilih nama siswa...',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  items: students
                      .map(
                        (u) => DropdownMenuItem<AppUser>(
                          value: u,
                          child: Text(
                            '${u.name.isNotEmpty ? u.name : u.username} · ${u.kelas.label} ${u.jurusan.label}',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _submitting
                      ? null
                      : (v) => setState(() {
                            _selectedUser = v;
                            _errorText = null;
                          }),
                ),
              ] else ...[
                Text(
                  'Data siswa',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _nameCtrl,
                  enabled: !_submitting,
                  decoration: const InputDecoration(
                    hintText: 'Nama lengkap siswa',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedKelas,
                        decoration: const InputDecoration(
                          labelText: 'Kelas',
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        items: kelasOptions
                            .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                            .toList(),
                        onChanged: _submitting
                            ? null
                            : (v) => setState(() => _selectedKelas = v ?? 'XII'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedJurusan,
                        decoration: const InputDecoration(
                          labelText: 'Jurusan',
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        items: jurusanOptions
                            .map((j) => DropdownMenuItem(value: j, child: Text(j)))
                            .toList(),
                        onChanged: _submitting
                            ? null
                            : (v) => setState(() => _selectedJurusan = v ?? 'RPL'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _phoneCtrl,
                  enabled: !_submitting,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    hintText: 'Nomor WhatsApp (opsional)',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ],

              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hari katering',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  TextButton(
                    onPressed: _submitting ? null : _toggleAllDays,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      _selectedDays.length == hariKerja.length
                          ? 'Kosongkan'
                          : 'Pilih semua (5 hari)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: hariKerja.map((day) {
                  final selected = _selectedDays.contains(day);
                  return InkWell(
                    onTap: _submitting ? null : () => _toggleDay(day),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.chipBackground,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        day,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.ink,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 18),
              Text(
                'Status pembayaran',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PaymentChoice(
                    label: 'Tunai (Lunas)',
                    selected: _paymentType == 'Tunai',
                    onTap: () => setState(() => _paymentType = 'Tunai'),
                  ),
                  _PaymentChoice(
                    label: 'QRIS / Transfer (Lunas)',
                    selected: _paymentType == 'QRIS',
                    onTap: () => setState(() => _paymentType = 'QRIS'),
                  ),
                  _PaymentChoice(
                    label: 'Pay Later (Belum lunas)',
                    selected: _paymentType == 'Pay Later',
                    onTap: () => setState(() => _paymentType = 'Pay Later'),
                  ),
                ],
              ),

              if (_errorText != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorText!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total (${_selectedDays.length} box × Rp 20.000)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppColors.inkVariant,
                      ),
                    ),
                    Text(
                      formatRupiah(_totalAmount),
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _submitting ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan pesanan'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected ? AppShadows.subtle : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppColors.primaryDark : AppColors.inkVariant,
          ),
        ),
      ),
    );
  }
}

class _PaymentChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.selectedPinkAlt : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
