import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../models/owner_models.dart';
import '../../providers/admin_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/logo_widget.dart';
import 'owner_metrics.dart';

/// Breakpoint responsif untuk sidebar permanen vs drawer di Dashboard Super Owner.
const double kOwnerDesktopBreakpoint = 900;

/// Shell khusus Dashboard Super Owner (`/owner/*`).
/// Menggunakan tema hangat krem `#FFF2E0` + aksen maroon `#9E003A`,
/// mendukung sidebar collapsible (`248px` ↔ `76px`) serta proteksi kunci layar
/// otomatis (auto-lock) bila Owner mengaktifkan password layar.
class OwnerShell extends ConsumerStatefulWidget {
  final Widget child;

  const OwnerShell({super.key, required this.child});

  @override
  ConsumerState<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends ConsumerState<OwnerShell> {
  bool _collapsed = false;
  bool _isLocked = false;
  Timer? _inactivityTimer;

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    super.dispose();
  }

  void _resetInactivityTimer(OwnerLockConfig lockConfig, int autoLockMinutes) {
    _inactivityTimer?.cancel();
    if (!lockConfig.isConfigured || _isLocked) return;
    _inactivityTimer = Timer(Duration(minutes: autoLockMinutes.clamp(1, 60)), () {
      if (mounted && lockConfig.isConfigured) {
        setState(() => _isLocked = true);
      }
    });
  }

  String _currentLocation(BuildContext context) {
    return GoRouterState.of(context).matchedLocation;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= kOwnerDesktopBreakpoint;
    final location = _currentLocation(context);
    final profile = ref.watch(currentUserProfileProvider).asData?.value;
    final lockConfig =
        ref.watch(ownerLockConfigProvider).asData?.value ?? const OwnerLockConfig();
    final settings =
        ref.watch(businessSettingsProvider).asData?.value ?? const BusinessSettings();
    final pendingCount = ref.watch(adminPendingCountProvider);

    final userName =
        profile?.name.isNotEmpty == true ? profile!.name : 'Super Owner';

    // Pastikan timer berjalan bila kunci layar aktif & sedang tidak terkunci
    if (lockConfig.isConfigured && !_isLocked && _inactivityTimer == null) {
      _resetInactivityTimer(lockConfig, settings.autoLockMinutes);
    } else if (!lockConfig.isConfigured && (_isLocked || _inactivityTimer != null)) {
      _inactivityTimer?.cancel();
      _inactivityTimer = null;
      if (_isLocked) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _isLocked = false);
        });
      }
    }

    void navigate(String path) {
      if (!isDesktop && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      context.go(path);
    }

    Future<void> logout() async {
      _inactivityTimer?.cancel();
      await ref.read(authServiceProvider).signOut();
      if (context.mounted) {
        context.go('/auth');
      }
    }

    void lockNow() {
      if (!lockConfig.isConfigured) return;
      _inactivityTimer?.cancel();
      setState(() => _isLocked = true);
    }

    Widget shellBody;
    if (isDesktop) {
      shellBody = Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            AnimatedContainer(
              duration: AppMotion.page,
              curve: AppMotion.easeOut,
              width: _collapsed ? 76 : 252,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 170;
                  return _OwnerSidebar(
                    collapsed: isCompact,
                    showCollapseToggle: true,
                    currentLocation: location,
                    userName: userName,
                    pendingCount: pendingCount,
                    canLock: lockConfig.isConfigured,
                    onToggleCollapse: () =>
                        setState(() => _collapsed = !_collapsed),
                    onNavigate: navigate,
                    onOpenKitchen: () => navigate('/admin/overview'),
                    onSwitchToMember: () => navigate('/home'),
                    onLockNow: lockNow,
                    onLogout: logout,
                  );
                },
              ),
            ),
            Expanded(child: widget.child),
          ],
        ),
      );
    } else {
      shellBody = Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surfaceVariant,
          elevation: 0,
          centerTitle: false,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(size: 28, shadows: AppShadows.subtle),
              const SizedBox(width: 10),
              Text(
                'Super Owner',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          actions: [
            if (lockConfig.isConfigured)
              IconButton(
                tooltip: 'Kunci layar',
                onPressed: lockNow,
                icon: const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.primaryDark,
                ),
              ),
          ],
        ),
        drawer: Drawer(
          width: 264,
          backgroundColor: AppColors.surfaceVariant,
          child: SafeArea(
            child: _OwnerSidebar(
              collapsed: false,
              showCollapseToggle: false,
              currentLocation: location,
              userName: userName,
              pendingCount: pendingCount,
              canLock: lockConfig.isConfigured,
              onToggleCollapse: () {},
              onNavigate: navigate,
              onOpenKitchen: () => navigate('/admin/overview'),
              onSwitchToMember: () => navigate('/home'),
              onLockNow: lockNow,
              onLogout: logout,
            ),
          ),
        ),
        body: widget.child,
      );
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) =>
          _resetInactivityTimer(lockConfig, settings.autoLockMinutes),
      onPointerMove: (_) =>
          _resetInactivityTimer(lockConfig, settings.autoLockMinutes),
      child: Stack(
        children: [
          shellBody,
          if (_isLocked && lockConfig.isConfigured)
            Positioned.fill(
              child: _OwnerLockOverlay(
                expectedHash: lockConfig.passwordHash,
                onUnlocked: () {
                  setState(() => _isLocked = false);
                  _resetInactivityTimer(lockConfig, settings.autoLockMinutes);
                },
                onBackToKitchen: () {
                  setState(() => _isLocked = false);
                  context.go('/admin/overview');
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _OwnerSidebar extends StatelessWidget {
  final bool collapsed;
  final bool showCollapseToggle;
  final String currentLocation;
  final String userName;
  final int pendingCount;
  final bool canLock;
  final VoidCallback onToggleCollapse;
  final ValueChanged<String> onNavigate;
  final VoidCallback onOpenKitchen;
  final VoidCallback onSwitchToMember;
  final VoidCallback onLockNow;
  final VoidCallback onLogout;

  const _OwnerSidebar({
    required this.collapsed,
    required this.showCollapseToggle,
    required this.currentLocation,
    required this.userName,
    required this.pendingCount,
    required this.canLock,
    required this.onToggleCollapse,
    required this.onNavigate,
    required this.onOpenKitchen,
    required this.onSwitchToMember,
    required this.onLockNow,
    required this.onLogout,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'SO';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceVariant,
        border: Border(
          right: BorderSide(color: Color(0xFFF0D8BE), width: 1),
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: collapsed ? 14 : 18,
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment:
            collapsed ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
        children: [
          // ==================== BRAND HEADER ====================
          if (collapsed) ...[
            const Tooltip(
              message: 'Dian Catering · Super Owner',
              child: AppLogo(size: 38, shadows: AppShadows.subtle),
            ),
            if (showCollapseToggle) ...[
              const SizedBox(height: 10),
              _OwnerCollapseButton(collapsed: true, onTap: onToggleCollapse),
            ],
          ] else ...[
            Row(
              children: [
                const AppLogo(size: 34, shadows: AppShadows.subtle),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dian Catering',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Super Owner',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showCollapseToggle) ...[
                  const SizedBox(width: 6),
                  _OwnerCollapseButton(
                    collapsed: false,
                    onTap: onToggleCollapse,
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 24),

          // ==================== 4 MENU SUPER OWNER ====================
          _OwnerNavItem(
            label: 'Finansial',
            icon: Icons.account_balance_wallet_outlined,
            collapsed: collapsed,
            selected: currentLocation.startsWith('/owner/finance') ||
                currentLocation == '/owner',
            onTap: () => onNavigate('/owner/finance'),
          ),
          const SizedBox(height: 4),
          _OwnerNavItem(
            label: 'Akun & Role',
            icon: Icons.manage_accounts_outlined,
            collapsed: collapsed,
            selected: currentLocation.startsWith('/owner/users'),
            onTap: () => onNavigate('/owner/users'),
          ),
          const SizedBox(height: 4),
          _OwnerNavItem(
            label: 'Log Aktivitas',
            icon: Icons.history_edu_outlined,
            collapsed: collapsed,
            selected: currentLocation.startsWith('/owner/logs'),
            onTap: () => onNavigate('/owner/logs'),
          ),
          const SizedBox(height: 4),
          _OwnerNavItem(
            label: 'Pengaturan',
            icon: Icons.tune_rounded,
            collapsed: collapsed,
            selected: currentLocation.startsWith('/owner/settings'),
            onTap: () => onNavigate('/owner/settings'),
          ),

          const Spacer(),
          const Divider(color: Color(0xFFEBD2B4), height: 22),

          // ==================== PINTASAN OPERASIONAL & AKUN ====================
          if (collapsed) ...[
            Tooltip(
              message: pendingCount > 0
                  ? 'Dashboard Dapur ($pendingCount pending ACC)'
                  : 'Dashboard Dapur',
              child: _CompactShortcutButton(
                icon: Icons.kitchen_outlined,
                showDot: pendingCount > 0,
                onTap: onOpenKitchen,
              ),
            ),
            const SizedBox(height: 8),
            Tooltip(
              message: 'Tampilan Member',
              child: _CompactShortcutButton(
                icon: Icons.storefront_outlined,
                onTap: onSwitchToMember,
              ),
            ),
            if (canLock) ...[
              const SizedBox(height: 8),
              Tooltip(
                message: 'Kunci layar',
                child: _CompactShortcutButton(
                  icon: Icons.lock_outline_rounded,
                  onTap: onLockNow,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Tooltip(
              message: 'Keluar ($userName)',
              child: IconButton(
                onPressed: onLogout,
                icon: const Icon(
                  Icons.logout_rounded,
                  size: 19,
                  color: AppColors.inkVariant,
                ),
              ),
            ),
          ] else ...[
            _ExpandedShortcutButton(
              label: 'Dashboard dapur',
              icon: Icons.kitchen_outlined,
              badgeCount: pendingCount,
              onTap: onOpenKitchen,
            ),
            const SizedBox(height: 8),
            _ExpandedShortcutButton(
              label: 'Tampilan member',
              icon: Icons.north_east_rounded,
              onTap: onSwitchToMember,
            ),
            if (canLock) ...[
              const SizedBox(height: 8),
              _ExpandedShortcutButton(
                label: 'Kunci layar',
                icon: Icons.lock_outline_rounded,
                onTap: onLockNow,
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _initials(userName),
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        'Super Owner',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Keluar',
                  onPressed: onLogout,
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 18,
                    color: AppColors.inkVariant,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OwnerCollapseButton extends StatelessWidget {
  final bool collapsed;
  final VoidCallback onTap;

  const _OwnerCollapseButton({required this.collapsed, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: collapsed ? 'Perbesar navigasi' : 'Perkecil navigasi',
      child: AppPressScale(
        pressedScale: 0.92,
        child: Material(
          color: AppColors.chipBackground,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 30,
              height: 30,
              child: Icon(
                collapsed
                    ? Icons.keyboard_double_arrow_right_rounded
                    : Icons.keyboard_double_arrow_left_rounded,
                size: 18,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OwnerNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool collapsed;
  final bool selected;
  final VoidCallback onTap;

  const _OwnerNavItem({
    required this.label,
    required this.icon,
    required this.collapsed,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = AppPressScale(
      pressedScale: 0.97,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
            height: 40,
            width: collapsed ? 44 : double.infinity,
            padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: collapsed
                ? Center(
                    child: Icon(
                      icon,
                      size: 19,
                      color: selected ? Colors.white : AppColors.inkVariant,
                    ),
                  )
                : Row(
                    children: [
                      Icon(
                        icon,
                        size: 18,
                        color: selected ? Colors.white : AppColors.inkVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight:
                                selected ? FontWeight.w500 : FontWeight.w400,
                            color: selected ? Colors.white : AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );

    if (collapsed) {
      return Tooltip(message: label, child: content);
    }
    return content;
  }
}

class _ExpandedShortcutButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final int badgeCount;
  final VoidCallback onTap;

  const _ExpandedShortcutButton({
    required this.label,
    required this.icon,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      pressedScale: 0.98,
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                if (badgeCount > 0) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Icon(icon, size: 15, color: AppColors.primaryDark),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactShortcutButton extends StatelessWidget {
  final IconData icon;
  final bool showDot;
  final VoidCallback onTap;

  const _CompactShortcutButton({
    required this.icon,
    this.showDot = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      pressedScale: 0.94,
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 42,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            alignment: Alignment.center,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 18, color: AppColors.primaryDark),
                if (showDot)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Layar kunci privasi Owner dengan desain underline bersih (tanpa keypad PIN raksasa).
class _OwnerLockOverlay extends StatefulWidget {
  final String expectedHash;
  final VoidCallback onUnlocked;
  final VoidCallback onBackToKitchen;

  const _OwnerLockOverlay({
    required this.expectedHash,
    required this.onUnlocked,
    required this.onBackToKitchen,
  });

  @override
  State<_OwnerLockOverlay> createState() => _OwnerLockOverlayState();
}

class _OwnerLockOverlayState extends State<_OwnerLockOverlay> {
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  String? _errorText;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  void _verify() {
    final input = _passCtrl.text.trim();
    if (input.isEmpty) {
      setState(() => _errorText = 'Masukkan password layar Owner.');
      return;
    }
    if (hashOwnerPassword(input) == widget.expectedHash) {
      widget.onUnlocked();
    } else {
      setState(() => _errorText = 'Password tidak sesuai.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: AppLogo(size: 64, shadows: AppShadows.cardElevated),
                ),
                const SizedBox(height: 20),
                Text(
                  'Ruang Owner terkunci',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Masukkan password privasi untuk membuka kembali data finansial & pengaturan.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    color: AppColors.inkVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  autofocus: true,
                  onSubmitted: (_) => _verify(),
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    color: AppColors.ink,
                  ),
                  decoration: InputDecoration(
                    filled: false,
                    hintText: 'Password layar Owner',
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppColors.border, width: 1.2),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppColors.primary, width: 1.8),
                    ),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 19,
                        color: AppColors.inkVariant,
                      ),
                    ),
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _errorText!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _verify,
                  child: const Text('Buka kunci'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: widget.onBackToKitchen,
                  child: const Text('Ke Dashboard Dapur'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
