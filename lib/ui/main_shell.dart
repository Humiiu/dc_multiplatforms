import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/motion.dart';
import '../core/theme.dart';
import '../providers/admin_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/logo_widget.dart';

/// Breakpoint responsif untuk berpindah dari bottom nav mobile ke top nav desktop.
const double kMemberDesktopBreakpoint = 900;

class MainShell extends ConsumerWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  int _index(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/order')) return 1;
    if (location.startsWith('/history')) return 2;
    if (location.startsWith('/profile')) return 3;
    return 0;
  }

  void _navigate(BuildContext context, int index) {
    const destinations = ['/home', '/order', '/history', '/profile'];
    context.go(destinations[index]);
  }

  String _initials(String? name) {
    final clean = (name ?? '').trim();
    if (clean.isEmpty) return 'DC';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= kMemberDesktopBreakpoint;
    final selectedIndex = _index(context);

    if (isDesktop) {
      final profile = ref.watch(currentUserProfileProvider).asData?.value;
      final isAdmin = ref.watch(isAdminProvider);
      final isOwner = ref.watch(isOwnerProvider);
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _DesktopTopNav(
              selectedIndex: selectedIndex,
              initials: _initials(profile?.name),
              isAdmin: isAdmin,
              isOwner: isOwner,
              onSelect: (index) => _navigate(context, index),
              onAdminTap: () =>
                  context.go(isOwner ? '/owner/finance' : '/admin/overview'),
              onProfileTap: () => _navigate(context, 3),
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: child,
      bottomNavigationBar: SizedBox(
        height: 64,
        child: SafeArea(
          top: false,
          bottom: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    height: 64,
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(alpha: 0.8),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A9E013A),
                          blurRadius: 8,
                          offset: Offset(0, -1),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _NavItem(
                          label: 'Home',
                          selected: selectedIndex == 0,
                          icon: selectedIndex == 0
                              ? Icons.home
                              : Icons.home_outlined,
                          onTap: () => _navigate(context, 0),
                        ),
                        _NavItem(
                          label: 'Order',
                          selected: selectedIndex == 1,
                          icon: Icons.restaurant_menu,
                          onTap: () => _navigate(context, 1),
                        ),
                        _NavItem(
                          label: 'History',
                          selected: selectedIndex == 2,
                          icon: Icons.history,
                          onTap: () => _navigate(context, 2),
                        ),
                        _NavItem(
                          label: 'Profile',
                          selected: selectedIndex == 3,
                          icon: selectedIndex == 3
                              ? Icons.person
                              : Icons.person_outline,
                          onTap: () => _navigate(context, 3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopTopNav extends StatelessWidget {
  final int selectedIndex;
  final String initials;
  final bool isAdmin;
  final bool isOwner;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdminTap;
  final VoidCallback onProfileTap;

  const _DesktopTopNav({
    required this.selectedIndex,
    required this.initials,
    required this.isAdmin,
    this.isOwner = false,
    required this.onSelect,
    required this.onAdminTap,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    const items = ['Home', 'Order', 'History', 'Profile'];

    return Container(
      height: 64,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surfaceVariant,
        border: Border(
          bottom: BorderSide(color: Color(0xFFF0D8BE), width: 1),
        ),
      ),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1184),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Row(
            children: [
              // Brand logo + wordmark
              InkWell(
                onTap: () => onSelect(0),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppLogo(size: 30, shadows: AppShadows.subtle),
                      const SizedBox(width: 10),
                      Text(
                        'Dian Catering',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),

              // Center navigation links
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    AppPressScale(
                      pressedScale: 0.96,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onSelect(i),
                          borderRadius: BorderRadius.circular(8),
                          child: AnimatedContainer(
                            duration: AppMotion.fast,
                            curve: AppMotion.easeOut,
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selectedIndex == i
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              items[i],
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: selectedIndex == i
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: selectedIndex == i
                                    ? Colors.white
                                    : AppColors.inkVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const Spacer(),

              // Right utility: Back to Admin (only for admins) + Avatar
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isAdmin) ...[
                    AppPressScale(
                      pressedScale: 0.96,
                      child: Material(
                        color: AppColors.chipBackground,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          onTap: onAdminTap,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 14,
                                  color: AppColors.primaryDark,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isOwner ? 'Ruang Owner' : 'Web Admin',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  AppPressScale(
                    pressedScale: 0.95,
                    child: Material(
                      color: AppColors.peach,
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        onTap: onProfileTap,
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 34,
                          height: 34,
                          child: Center(
                            child: Text(
                              initials,
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

class _NavItem extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final targetColor = selected ? AppColors.primary : const Color(0xFF4A3A3A);
    return Expanded(
      child: AppPressScale(
        pressedScale: 0.94,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: TweenAnimationBuilder<Color?>(
              duration: AppMotion.normal,
              curve: AppMotion.easeOut,
              tween: ColorTween(end: targetColor),
              builder: (context, color, _) {
                final activeColor = color ?? targetColor;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedScale(
                      scale: selected ? 1.06 : 1.0,
                      duration: AppMotion.normal,
                      curve: AppMotion.easeOut,
                      child: Icon(icon, color: activeColor, size: 24),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: AppTextStyles.navLabel.copyWith(
                        color: activeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
