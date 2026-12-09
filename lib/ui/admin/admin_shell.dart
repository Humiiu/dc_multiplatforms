import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../providers/admin_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/logo_widget.dart';

/// Breakpoint responsif untuk menampilkan sidebar permanen vs drawer.
const double kAdminDesktopBreakpoint = 900;

/// Shell utama Web Admin Dashboard Dian Catering.
/// Sidebar mendukung mode expand (240px) & minimize (76px, logo + ikon saja),
/// serta menyembunyikan menu finansial dari karyawan (Owner ketuk logo 5x).
class AdminShell extends ConsumerStatefulWidget {
  final Widget child;

  const AdminShell({super.key, required this.child});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _logoTapCount = 0;
  DateTime? _lastLogoTap;
  bool _collapsed = false;

  void _handleLogoTap() {
    final now = DateTime.now();
    if (_lastLogoTap != null &&
        now.difference(_lastLogoTap!) > const Duration(seconds: 2)) {
      _logoTapCount = 0;
    }
    _lastLogoTap = now;
    _logoTapCount += 1;

    if (_logoTapCount >= 5) {
      _logoTapCount = 0;
      if (ref.read(isOwnerProvider)) {
        context.go('/owner/finance');
      }
    }
  }

  String _currentLocation(BuildContext context) {
    return GoRouterState.of(context).matchedLocation;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= kAdminDesktopBreakpoint;
    final location = _currentLocation(context);
    final profile = ref.watch(currentUserProfileProvider).asData?.value;
    final pendingCount = ref.watch(adminPendingCountProvider);
    final isOwner = ref.watch(isOwnerProvider);
    final userName =
        profile?.name.isNotEmpty == true ? profile!.name : 'Tim Dapur';

    void navigate(String path) {
      if (!isDesktop && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      context.go(path);
    }

    void switchToMember() {
      if (!isDesktop && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      context.go('/home');
    }

    Future<void> logout() async {
      await ref.read(authServiceProvider).signOut();
      if (context.mounted) {
        context.go('/auth');
      }
    }

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            AnimatedContainer(
              duration: AppMotion.page,
              curve: AppMotion.easeOut,
              width: _collapsed ? 76 : 248,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Gunakan width aktual saat animasi agar tidak pernah overflow
                  final isCompact = constraints.maxWidth < 170;
                  return _AdminSidebar(
                    collapsed: isCompact,
                    showCollapseToggle: true,
                    currentLocation: location,
                    pendingCount: pendingCount,
                    isOwner: isOwner,
                    userName: userName,
                    onToggleCollapse: () =>
                        setState(() => _collapsed = !_collapsed),
                    onLogoTap: _handleLogoTap,
                    onNavigate: navigate,
                    onSwitchToOwner: () => navigate('/owner/finance'),
                    onSwitchToMember: switchToMember,
                    onLogout: logout,
                  );
                },
              ),
            ),
            Expanded(child: widget.child),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceVariant,
        elevation: 0,
        centerTitle: false,
        title: GestureDetector(
          onTap: _handleLogoTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(size: 28, shadows: AppShadows.subtle),
              const SizedBox(width: 10),
              Text(
                'Dian Catering',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
      drawer: Drawer(
        width: 260,
        backgroundColor: AppColors.surfaceVariant,
        child: SafeArea(
          child: _AdminSidebar(
            collapsed: false,
            showCollapseToggle: false,
            currentLocation: location,
            pendingCount: pendingCount,
            isOwner: isOwner,
            userName: userName,
            onToggleCollapse: () {},
            onLogoTap: _handleLogoTap,
            onNavigate: navigate,
            onSwitchToOwner: () => navigate('/owner/finance'),
            onSwitchToMember: switchToMember,
            onLogout: logout,
          ),
        ),
      ),
      body: widget.child,
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  final bool collapsed;
  final bool showCollapseToggle;
  final String currentLocation;
  final int pendingCount;
  final bool isOwner;
  final String userName;
  final VoidCallback onToggleCollapse;
  final VoidCallback onLogoTap;
  final ValueChanged<String> onNavigate;
  final VoidCallback onSwitchToOwner;
  final VoidCallback onSwitchToMember;
  final VoidCallback onLogout;

  const _AdminSidebar({
    required this.collapsed,
    required this.showCollapseToggle,
    required this.currentLocation,
    required this.pendingCount,
    required this.isOwner,
    required this.userName,
    required this.onToggleCollapse,
    required this.onLogoTap,
    required this.onNavigate,
    required this.onSwitchToOwner,
    required this.onSwitchToMember,
    required this.onLogout,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'TD';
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
          // ==================== BRAND HEADER + MINIMIZE TOGGLE ====================
          if (collapsed) ...[
            GestureDetector(
              onTap: onLogoTap,
              behavior: HitTestBehavior.opaque,
              child: const Tooltip(
                message: 'Dian Catering',
                child: AppLogo(size: 38, shadows: AppShadows.subtle),
              ),
            ),
            if (showCollapseToggle) ...[
              const SizedBox(height: 10),
              _CollapseButton(
                collapsed: true,
                onTap: onToggleCollapse,
              ),
            ],
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: onLogoTap,
                    behavior: HitTestBehavior.opaque,
                    child: Row(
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
                                'Operasional Dapur',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.inkVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (showCollapseToggle) ...[
                  const SizedBox(width: 6),
                  _CollapseButton(
                    collapsed: false,
                    onTap: onToggleCollapse,
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 24),

          // ==================== 4 MENU OPERASIONAL ====================
          _SidebarNavItem(
            label: 'Overview',
            icon: Icons.home_outlined,
            collapsed: collapsed,
            selected: currentLocation.startsWith('/admin/overview') ||
                currentLocation == '/admin',
            onTap: () => onNavigate('/admin/overview'),
          ),
          const SizedBox(height: 4),
          _SidebarNavItem(
            label: 'Pesanan',
            icon: Icons.receipt_long_outlined,
            collapsed: collapsed,
            selected: currentLocation.startsWith('/admin/orders'),
            badgeCount: pendingCount,
            onTap: () => onNavigate('/admin/orders'),
          ),
          const SizedBox(height: 4),
          _SidebarNavItem(
            label: 'Absensi ambil',
            icon: Icons.fact_check_outlined,
            collapsed: collapsed,
            selected: currentLocation.startsWith('/admin/attendance'),
            onTap: () => onNavigate('/admin/attendance'),
          ),
          const SizedBox(height: 4),
          _SidebarNavItem(
            label: 'Menu mingguan',
            icon: Icons.restaurant_menu_outlined,
            collapsed: collapsed,
            selected: currentLocation.startsWith('/admin/menu'),
            onTap: () => onNavigate('/admin/menu'),
          ),

          const Spacer(),
          const Divider(color: Color(0xFFEBD2B4), height: 24),

          // ==================== FOOTER ACTIONS ====================
          if (collapsed) ...[
            if (isOwner) ...[
              Tooltip(
                message: 'Kembali ke Ruang Owner',
                child: AppPressScale(
                  pressedScale: 0.94,
                  child: Material(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: onSwitchToOwner,
                      borderRadius: BorderRadius.circular(10),
                      child: const SizedBox(
                        width: 42,
                        height: 40,
                        child: Icon(
                          Icons.workspace_premium_outlined,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Tooltip(
              message: 'Tampilan member',
              child: AppPressScale(
                pressedScale: 0.94,
                child: Material(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: onSwitchToMember,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 42,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.storefront_outlined,
                        size: 18,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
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
            if (isOwner) ...[
              AppPressScale(
                pressedScale: 0.98,
                child: Material(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: onSwitchToOwner,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Ruang Owner',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const Icon(
                            Icons.arrow_back_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            AppPressScale(
              pressedScale: 0.98,
              child: Material(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: onSwitchToMember,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border, width: 1),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tampilan member',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const Icon(
                          Icons.north_east_rounded,
                          size: 14,
                          color: AppColors.primaryDark,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.peach,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _initials(userName),
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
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
                        'Admin Dapur',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: AppColors.inkVariant,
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

class _CollapseButton extends StatelessWidget {
  final bool collapsed;
  final VoidCallback onTap;

  const _CollapseButton({
    required this.collapsed,
    required this.onTap,
  });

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

class _SidebarNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool collapsed;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.label,
    required this.icon,
    required this.collapsed,
    required this.selected,
    this.badgeCount = 0,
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
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(
                          icon,
                          size: 19,
                          color: selected ? Colors.white : AppColors.inkVariant,
                        ),
                        if (badgeCount > 0)
                          Positioned(
                            right: -4,
                            top: -3,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.peach
                                    : AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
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
                      if (badgeCount > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.white.withValues(alpha: 0.22)
                                : AppColors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );

    if (collapsed) {
      final tip = badgeCount > 0 ? '$label ($badgeCount pending)' : label;
      return Tooltip(message: tip, child: content);
    }
    return content;
  }
}
