import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../models/user.dart';
import '../../providers/admin_provider.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';

/// Halaman Manajemen Akun & Role (`/owner/users`) — khusus Super Owner.
/// Memungkinkan promosi/penurunan role (`user` / `admin` / `owner`) langsung dari web.
class OwnerUsersPage extends ConsumerStatefulWidget {
  const OwnerUsersPage({super.key});

  @override
  ConsumerState<OwnerUsersPage> createState() => _OwnerUsersPageState();
}

class _OwnerUsersPageState extends ConsumerState<OwnerUsersPage> {
  UserRole? _roleFilter; // null = semua
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();
  final Set<String> _busyUids = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _changeRole(AppUser target, UserRole newRole) async {
    if (target.role == newRole || _busyUids.contains(target.uid)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Ubah role akun?',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Akun ${target.name.isNotEmpty ? target.name : target.username} '
          '(@${target.username}) akan diubah dari ${target.role.displayName} '
          'menjadi ${newRole.displayName}.',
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
            child: const Text('Simpan role'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busyUids.add(target.uid));
    try {
      await ref
          .read(databaseServiceProvider)
          .updateUserRole(target.uid, newRole);
      await recordAdminAuditLog(
        ref,
        action: 'role_changed',
        category: 'akun',
        summary:
            'Ubah role ${target.name.isNotEmpty ? target.name : target.username} (@${target.username}): '
            '${target.role.displayName} -> ${newRole.displayName}',
        targetId: target.uid,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Role ${target.name.isNotEmpty ? target.name : target.username} diubah ke ${newRole.displayName}.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah role: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyUids.remove(target.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    final allUsers = usersAsync.asData?.value ?? const <AppUser>[];
    final currentUid = ref.watch(authStateProvider).asData?.value?.uid ?? '';

    final ownerCount = allUsers.where((u) => u.role == UserRole.owner).length;
    final adminCount = allUsers.where((u) => u.role == UserRole.admin).length;
    final memberCount = allUsers.where((u) => u.role == UserRole.user).length;

    final query = _searchQuery.trim().toLowerCase();
    final filtered = allUsers.where((u) {
      if (_roleFilter != null && u.role != _roleFilter) return false;
      if (query.isNotEmpty) {
        final hay = [
          u.name,
          u.username,
          u.phone,
          u.kelas.label,
          u.jurusan.label,
          u.role.displayName,
        ].join(' ').toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    // Urutkan: Owner di atas, lalu Admin, lalu Member (alfabetis)
    int roleRank(UserRole r) => switch (r) {
          UserRole.owner => 0,
          UserRole.admin => 1,
          UserRole.user => 2,
        };
    filtered.sort((a, b) {
      final cmp = roleRank(a.role).compareTo(roleRank(b.role));
      if (cmp != 0) return cmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPad = constraints.maxWidth >= 700 ? 36.0 : 20.0;
          final isWide = constraints.maxWidth >= 820;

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
                    // ==================== HEADER ====================
                    Text(
                      'Akun & Role',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Atur hak akses Super Owner, Admin Dapur, dan Member secara real-time.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        color: AppColors.inkVariant,
                      ),
                    ),
                    const SizedBox(height: 22),

                    // ==================== FILTER & SEARCH ====================
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _RoleFilterPill(
                              label: 'Semua',
                              count: allUsers.length,
                              selected: _roleFilter == null,
                              onTap: () => setState(() => _roleFilter = null),
                            ),
                            _RoleFilterPill(
                              label: 'Super Owner',
                              count: ownerCount,
                              selected: _roleFilter == UserRole.owner,
                              onTap: () =>
                                  setState(() => _roleFilter = UserRole.owner),
                            ),
                            _RoleFilterPill(
                              label: 'Admin Dapur',
                              count: adminCount,
                              selected: _roleFilter == UserRole.admin,
                              onTap: () =>
                                  setState(() => _roleFilter = UserRole.admin),
                            ),
                            _RoleFilterPill(
                              label: 'Member',
                              count: memberCount,
                              selected: _roleFilter == UserRole.user,
                              onTap: () =>
                                  setState(() => _roleFilter = UserRole.user),
                            ),
                          ],
                        ),
                        SizedBox(
                          width: 260,
                          height: 42,
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              color: AppColors.ink,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari nama, username, kelas...',
                              hintStyle: GoogleFonts.plusJakartaSans(
                                fontSize: 13.5,
                                color: AppColors.inkVariant,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: AppColors.inkVariant,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                      ),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 0,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFF0D8BE),
                                  width: 1,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primary,
                                  width: 1.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // ==================== USERS CARD ====================
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppShadows.cardShadow,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: usersAsync.isLoading && !usersAsync.hasValue
                          ? const Padding(
                              padding: EdgeInsets.all(48),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : filtered.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(48),
                                  child: Center(
                                    child: Text(
                                      'Tidak ada akun yang cocok dengan pencarian.',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14,
                                        color: AppColors.inkVariant,
                                      ),
                                    ),
                                  ),
                                )
                              : Column(
                                  children: [
                                    for (var i = 0; i < filtered.length; i++) ...[
                                      _UserRoleRow(
                                        user: filtered[i],
                                        isSelf: filtered[i].uid == currentUid,
                                        isWide: isWide,
                                        busy: _busyUids.contains(filtered[i].uid),
                                        onChangeRole: (newRole) =>
                                            _changeRole(filtered[i], newRole),
                                      ),
                                      if (i < filtered.length - 1)
                                        const Divider(
                                          color: Color(0xFFF3E5D8),
                                          height: 1,
                                        ),
                                    ],
                                  ],
                                ),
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
}

class _RoleFilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _RoleFilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      pressedScale: 0.96,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.chipBackground,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$label · $count',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UserRoleRow extends StatelessWidget {
  final AppUser user;
  final bool isSelf;
  final bool isWide;
  final bool busy;
  final ValueChanged<UserRole> onChangeRole;

  const _UserRoleRow({
    required this.user,
    required this.isSelf,
    required this.isWide,
    required this.busy,
    required this.onChangeRole,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'DC';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        user.name.isNotEmpty ? user.name : user.username;
    final (badgeBg, badgeFg) = switch (user.role) {
      UserRole.owner => (AppColors.primary, Colors.white),
      UserRole.admin => (AppColors.chipBackground, AppColors.primaryDark),
      UserRole.user => (AppColors.surfaceVariant, AppColors.inkVariant),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: user.role == UserRole.owner
                  ? AppColors.primary
                  : AppColors.peach,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(displayName),
              style: GoogleFonts.playfairDisplay(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: user.role == UserRole.owner
                    ? Colors.white
                    : AppColors.primaryDark,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      displayName,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    if (isSelf)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.selectedPinkAlt,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Akun kamu',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '@${user.username} · ${user.kelas.label} ${user.jurusan.label}'
                  '${isWide && user.phone.isNotEmpty ? " · ${user.phone}" : ""}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: AppColors.inkVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (busy)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            )
          else if (isSelf)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                user.role.displayName,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: badgeFg,
                ),
              ),
            )
          else
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<UserRole>(
                  value: user.role,
                  isDense: true,
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: badgeFg,
                  ),
                  dropdownColor: Colors.white,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: badgeFg,
                  ),
                  selectedItemBuilder: (context) => UserRole.values
                      .map(
                        (r) => Center(
                          child: Text(
                            r.displayName,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: badgeFg,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  items: UserRole.values
                      .map(
                        (r) => DropdownMenuItem<UserRole>(
                          value: r,
                          child: Text(
                            r.displayName,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (next) {
                    if (next != null) onChangeRole(next);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
