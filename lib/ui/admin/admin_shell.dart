import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../providers/user_provider.dart';
import '../../services/auth_service.dart';

/// Breakpoint responsif untuk menampilkan sidebar permanen vs drawer.
const double kAdminDesktopBreakpoint = 900;

/// Shell utama Web Admin Dashboard Dian Catering.
/// Sidebar hanya menampilkan 4 modul operasional agar data finansial tetap
/// tersembunyi dari karyawan (Owner mengakses lewat ketuk logo 5x).
class AdminShell extends ConsumerStatefulWidget {
  final Widget child;

  const AdminShell({super.key, required this.child});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _logoTapCount = 0;
  DateTime? _lastLogoTap;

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
      context.go('/admin/finance');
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

    final sidebar = _AdminSidebar(
      currentLocation: location,
      userName: profile?.name.isNotEmpty == true ? profile!.name : 'Tim Dapur',
      onLogoTap: _handleLogoTap,
      onNavigate: (path) {
        if (!isDesktop && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        context.go(path);
      },
      onSwitchToMember: () {
        if (!isDesktop && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        context.go('/home');
      },
      onLogout: () async {
        await ref.read(authServiceProvider).signOut();
        if (context.mounted) {
          context.go('/auth');
        }
      },
    );

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            SizedBox(width: 240, child: sidebar),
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
          child: Text(
            'Dian Catering',
            style: GoogleFonts.playfairDisplay(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
      drawer: Drawer(
        width: 260,
        backgroundColor: AppColors.surfaceVariant,
        child: SafeArea(child: sidebar),
      ),
      body: widget.child,
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  final String currentLocation;
  final String userName;
  final VoidCallback onLogoTap;
  final ValueChanged<String> onNavigate;
  final VoidCallback onSwitchToMember;
  final VoidCallback onLogout;

  const _AdminSidebar({
    required this.currentLocation,
    required this.userName,
    required this.onLogoTap,
    required this.onNavigate,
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand Wordmark (ketuk 5x untuk akses Owner Finansial)
          GestureDetector(
            onTap: onLogoTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dian Catering',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Operasional Dapur',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.inkVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),

          // 4 Menu Operasional (Finansial disembunyikan dari sidebar)
          _SidebarNavItem(
            label: 'Overview',
            icon: Icons.home_outlined,
            selected: currentLocation.startsWith('/admin/overview') ||
                currentLocation == '/admin',
            onTap: () => onNavigate('/admin/overview'),
          ),
          const SizedBox(height: 4),
          _SidebarNavItem(
            label: 'Pesanan',
            icon: Icons.receipt_long_outlined,
            selected: currentLocation.startsWith('/admin/orders'),
            onTap: () => onNavigate('/admin/orders'),
          ),
          const SizedBox(height: 4),
          _SidebarNavItem(
            label: 'Absensi ambil',
            icon: Icons.fact_check_outlined,
            selected: currentLocation.startsWith('/admin/attendance'),
            onTap: () => onNavigate('/admin/attendance'),
          ),
          const SizedBox(height: 4),
          _SidebarNavItem(
            label: 'Menu mingguan',
            icon: Icons.restaurant_menu_outlined,
            selected: currentLocation.startsWith('/admin/menu'),
            onTap: () => onNavigate('/admin/menu'),
          ),

          const Spacer(),
          const Divider(color: Color(0xFFEBD2B4), height: 24),

          // Switch ke Tampilan Member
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

          // Profile + Logout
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
                    fontWeight: FontWeight.w600,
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
                        fontWeight: FontWeight.w500,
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
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      pressedScale: 0.985,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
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
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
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
  }
}
