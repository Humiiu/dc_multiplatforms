import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../models/menu.dart';
import '../../providers/admin_provider.dart';
import '../../providers/menu_provider.dart';
import '../../services/database_service.dart';
import '../../services/image_upload_service.dart';
import '../../widgets/smart_image.dart';
import 'admin_metrics.dart';

/// Halaman Kelola Menu Mingguan & Bank Template Lauk (`/admin/menu`).
/// Perubahan pada jadwal Senin–Jumat tersimpan langsung ke `/menus/{day}`
/// dan otomatis memperbarui aplikasi & Web Member secara real-time.
class AdminMenuPage extends ConsumerStatefulWidget {
  const AdminMenuPage({super.key});

  @override
  ConsumerState<AdminMenuPage> createState() => _AdminMenuPageState();
}

class _AdminMenuPageState extends ConsumerState<AdminMenuPage> {
  bool _rollingBusy = false;

  Future<void> _openEditDayDialog(CateringDayMenu menu) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _DayMenuEditorDialog(menu: menu),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Menu hari ${menu.name} berhasil diperbarui.')),
      );
    }
  }

  Future<void> _openTemplateDialog({MenuTemplate? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _MenuTemplateDialog(existing: existing),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Template lauk ditambahkan ke bank template.'
                : 'Template lauk diperbarui.',
          ),
        ),
      );
    }
  }

  Future<void> _saveDayAsTemplate(CateringDayMenu menu) async {
    try {
      final tpl = MenuTemplate(
        id: '',
        title: menu.title,
        description: menu.description,
        imageUrl: menu.imageUrl,
        createdAt: DateTime.now(),
      );
      await ref.read(databaseServiceProvider).saveMenuTemplate(tpl);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${menu.title}" disimpan ke bank template lauk.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan template: $e')),
      );
    }
  }

  Future<void> _seedTemplatesFromActiveMenus(List<CateringDayMenu> menus) async {
    setState(() => _rollingBusy = true);
    try {
      final db = ref.read(databaseServiceProvider);
      for (final menu in menus) {
        await db.saveMenuTemplate(
          MenuTemplate(
            id: '',
            title: menu.title,
            description: menu.description,
            imageUrl: menu.imageUrl,
            createdAt: DateTime.now(),
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('5 menu minggu ini berhasil disalin ke bank template.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyalin template: $e')),
      );
    } finally {
      if (mounted) setState(() => _rollingBusy = false);
    }
  }

  Future<void> _applyTemplateToDay(
    MenuTemplate template,
    String dayKey,
  ) async {
    final idx = hariKerjaDb.indexOf(dayKey.toLowerCase());
    final dayName = idx >= 0 ? hariKerja[idx] : dayKey;
    try {
      final menu = CateringDayMenu(
        key: dayKey.toLowerCase(),
        name: dayName,
        dayLabel: weekdayLabelForCurrentWeek(dayKey),
        title: template.title,
        description: template.description,
        price: AppConstants.defaultDailyPrice,
        imageUrl: template.imageUrl,
      );
      await ref.read(databaseServiceProvider).setDayMenu(dayKey, menu);
      await recordAdminAuditLog(
        ref,
        action: 'menu_updated',
        category: 'menu',
        summary: 'Pasang template "${template.title}" ke hari $dayName',
        targetId: dayKey,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${template.title}" dipasang untuk hari $dayName.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memasang template: $e')),
      );
    }
  }

  Future<void> _deleteTemplate(MenuTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Hapus template lauk?',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Template "${template.title}" akan dihapus dari bank template. Jadwal menu aktif yang sudah dipasang tidak ikut berubah.',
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
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(databaseServiceProvider).deleteMenuTemplate(template.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Template "${template.title}" dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus template: $e')),
      );
    }
  }

  Future<void> _rollingFiveDays(List<MenuTemplate> templates) async {
    if (templates.isEmpty || _rollingBusy) return;

    final pool = List<MenuTemplate>.from(templates)..shuffle();
    final preview = <CateringDayMenu>[];
    for (var i = 0; i < hariKerjaDb.length; i++) {
      final tpl = pool[i % pool.length];
      final key = hariKerjaDb[i];
      preview.add(
        CateringDayMenu(
          key: key,
          name: hariKerja[i],
          dayLabel: weekdayLabelForCurrentWeek(key),
          title: tpl.title,
          description: tpl.description,
          price: AppConstants.defaultDailyPrice,
          imageUrl: tpl.imageUrl,
        ),
      );
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Terapkan rotasi 5 hari?',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Susunan berikut akan langsung mengganti menu aktif Senin–Jumat:',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  color: AppColors.inkVariant,
                ),
              ),
              const SizedBox(height: 14),
              for (final item in preview)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 68,
                        child: Text(
                          item.name,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Terapkan jadwal'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _rollingBusy = true);
    try {
      await ref.read(databaseServiceProvider).setWeeklyMenusBatch(preview);
      await recordAdminAuditLog(
        ref,
        action: 'menu_rolled',
        category: 'menu',
        summary:
            'Rolling jadwal Senin–Jumat (${preview.map((e) => e.title).join(', ')})',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jadwal Senin–Jumat berhasil di-rolling dari bank template.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal rolling menu: $e')),
      );
    } finally {
      if (mounted) setState(() => _rollingBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final weeklyMenusAsync = ref.watch(weeklyMenuProvider);
    final templatesAsync = ref.watch(adminMenuTemplatesProvider);
    final activeMenus =
        weeklyMenusAsync.asData?.value ?? CateringDayMenu.defaultWeeklyMenu;
    final templates = templatesAsync.asData?.value ?? const <MenuTemplate>[];
    final todayName = operationalDayName();
    final isWeekend = isWeekendNow();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPad = constraints.maxWidth >= 700 ? 36.0 : 20.0;
          final wideTemplates = constraints.maxWidth >= 1040
              ? 3
              : (constraints.maxWidth >= 680 ? 2 : 1);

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
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 14,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Menu mingguan',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Atur lauk utama Senin–Jumat yang tampil real-time di aplikasi & web siswa.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: AppColors.inkVariant,
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            OutlinedButton.icon(
                              onPressed: (templates.isEmpty || _rollingBusy)
                                  ? null
                                  : () => _rollingFiveDays(templates),
                              icon: const Icon(Icons.shuffle_rounded, size: 18),
                              label: const Text('Rolling 5 hari'),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                side: const BorderSide(
                                  color: AppColors.border,
                                  width: 1.1,
                                ),
                                foregroundColor: AppColors.primaryDark,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: () => _openTemplateDialog(),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Template baru'),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ==================== JADWAL AKTIF SENIN-JUMAT ====================
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppShadows.cardShadow,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Jadwal aktif · ${currentWeekLabel()}',
                                      style: GoogleFonts.playfairDisplay(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Harga flat Rp 20.000 / box untuk semua hari',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12.5,
                                        color: AppColors.inkVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.successSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Sinkron ke member',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF15803D),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(color: Color(0xFFF3E5D8), height: 1),
                          for (var i = 0; i < activeMenus.length; i++) ...[
                            _ActiveDayMenuRow(
                              menu: activeMenus[i],
                              isToday: !isWeekend &&
                                  activeMenus[i].name.toLowerCase() ==
                                      todayName.toLowerCase(),
                              onEdit: () => _openEditDayDialog(activeMenus[i]),
                              onSaveAsTemplate: () =>
                                  _saveDayAsTemplate(activeMenus[i]),
                            ),
                            if (i < activeMenus.length - 1)
                              const Divider(
                                color: Color(0xFFF3E5D8),
                                height: 1,
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),

                    // ==================== BANK TEMPLATE LAUK ====================
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Bank template lauk',
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.chipBackground,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${templates.length}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Simpan lauk andalan sekali saja, lalu pasang ke Senin–Jumat dengan 1 klik.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13.5,
                                color: AppColors.inkVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (templatesAsync.isLoading && !templatesAsync.hasValue)
                      const Padding(
                        padding: EdgeInsets.all(36),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    else if (templates.isEmpty)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: AppShadows.cardShadow,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 42,
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.restaurant_menu_outlined,
                              size: 36,
                              color: AppColors.inkVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Bank template lauk masih kosong',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tambahkan menu andalan dapur atau salin langsung 5 menu dari jadwal minggu ini.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: AppColors.inkVariant,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              alignment: WrapAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _rollingBusy
                                      ? null
                                      : () => _seedTemplatesFromActiveMenus(
                                            activeMenus,
                                          ),
                                  icon: const Icon(
                                    Icons.copy_all_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Salin 5 menu minggu ini',
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: () => _openTemplateDialog(),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Tambah template'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    else
                      _TemplateGrid(
                        columns: wideTemplates,
                        templates: templates,
                        onApplyToDay: _applyTemplateToDay,
                        onEdit: (t) => _openTemplateDialog(existing: t),
                        onDelete: _deleteTemplate,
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

class _ActiveDayMenuRow extends StatelessWidget {
  final CateringDayMenu menu;
  final bool isToday;
  final VoidCallback onEdit;
  final VoidCallback onSaveAsTemplate;

  const _ActiveDayMenuRow({
    required this.menu,
    required this.isToday,
    required this.onEdit,
    required this.onSaveAsTemplate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isToday
          ? AppColors.selectedPinkAlt.withValues(alpha: 0.45)
          : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _MenuThumbnail(imageUrl: menu.imageUrl, size: 68),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isToday
                            ? AppColors.primary
                            : AppColors.chipBackground,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isToday ? '${menu.name} · Hari ini' : menu.name,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isToday ? Colors.white : AppColors.primaryDark,
                        ),
                      ),
                    ),
                    if (menu.dayLabel.isNotEmpty &&
                        menu.dayLabel.toLowerCase() != menu.name.toLowerCase())
                      Text(
                        menu.dayLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppColors.inkVariant,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  menu.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (menu.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    menu.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppColors.inkVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Tooltip(
            message: 'Simpan ke bank template',
            child: IconButton(
              onPressed: onSaveAsTemplate,
              icon: const Icon(
                Icons.bookmark_add_outlined,
                size: 20,
                color: AppColors.inkVariant,
              ),
            ),
          ),
          const SizedBox(width: 4),
          OutlinedButton(
            onPressed: onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.borderSelected, width: 1.1),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Ubah',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplateGrid extends StatelessWidget {
  final int columns;
  final List<MenuTemplate> templates;
  final Future<void> Function(MenuTemplate template, String dayKey) onApplyToDay;
  final ValueChanged<MenuTemplate> onEdit;
  final ValueChanged<MenuTemplate> onDelete;

  const _TemplateGrid({
    required this.columns,
    required this.templates,
    required this.onApplyToDay,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    const gap = 16.0;
    final rows = <Widget>[];
    for (var i = 0; i < templates.length; i += columns) {
      final slice = templates.sublist(
        i,
        (i + columns).clamp(0, templates.length),
      );
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var j = 0; j < columns; j++) ...[
              Expanded(
                child: j < slice.length
                    ? _TemplateCard(
                        template: slice[j],
                        onApplyToDay: (dayKey) =>
                            onApplyToDay(slice[j], dayKey),
                        onEdit: () => onEdit(slice[j]),
                        onDelete: () => onDelete(slice[j]),
                      )
                    : const SizedBox.shrink(),
              ),
              if (j < columns - 1) const SizedBox(width: gap),
            ],
          ],
        ),
      );
      if (i + columns < templates.length) {
        rows.add(const SizedBox(height: gap));
      }
    }

    return Column(children: rows);
  }
}

class _TemplateCard extends StatelessWidget {
  final MenuTemplate template;
  final ValueChanged<String> onApplyToDay;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TemplateCard({
    required this.template,
    required this.onApplyToDay,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MenuThumbnail(imageUrl: template.imageUrl, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      template.description.isNotEmpty
                          ? template.description
                          : 'Belum ada rincian lauk pendamping.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppColors.inkVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFF3E5D8), height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              PopupMenuButton<String>(
                onSelected: onApplyToDay,
                tooltip: 'Pasang ke jadwal hari',
                itemBuilder: (context) => [
                  for (var i = 0; i < hariKerja.length; i++)
                    PopupMenuItem<String>(
                      value: hariKerjaDb[i],
                      child: Text('Pasang ke ${hariKerja[i]}'),
                    ),
                ],
                child: AppPressScale(
                  pressedScale: 0.96,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.chipBackground,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 14,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Pasang ke hari',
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
              const Spacer(),
              IconButton(
                tooltip: 'Ubah template',
                onPressed: onEdit,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.inkVariant,
                ),
              ),
              IconButton(
                tooltip: 'Hapus template',
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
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

class _MenuThumbnail extends StatelessWidget {
  final String? imageUrl;
  final double size;

  const _MenuThumbnail({required this.imageUrl, this.size = 68});

  @override
  Widget build(BuildContext context) {
    final hasUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: size,
        height: size,
        child: hasUrl
            ? SmartImage(
                imageUrl: imageUrl!.trim(),
                fit: BoxFit.cover,
                placeholderBuilder: (_) => _placeholder(),
                errorBuilder: (_) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.chipBackground, AppColors.peach],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_rounded,
        size: size * 0.38,
        color: AppColors.primaryDark.withValues(alpha: 0.7),
      ),
    );
  }
}

/// Dialog ubah menu untuk satu hari kerja (Senin–Jumat).
class _DayMenuEditorDialog extends ConsumerStatefulWidget {
  final CateringDayMenu menu;

  const _DayMenuEditorDialog({required this.menu});

  @override
  ConsumerState<_DayMenuEditorDialog> createState() =>
      _DayMenuEditorDialogState();
}

class _DayMenuEditorDialogState extends ConsumerState<_DayMenuEditorDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _dayLabelCtrl;
  late final TextEditingController _imageUrlCtrl;
  String? _uploadedDataUri;

  bool _uploading = false;
  bool _saving = false;
  String? _errorText;

  String get _effectiveImageUrl {
    if (_uploadedDataUri != null && _uploadedDataUri!.isNotEmpty) {
      return _uploadedDataUri!;
    }
    return _imageUrlCtrl.text.trim();
  }

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.menu.title);
    _descCtrl = TextEditingController(text: widget.menu.description);
    _dayLabelCtrl = TextEditingController(
      text: widget.menu.dayLabel.isNotEmpty
          ? widget.menu.dayLabel
          : weekdayLabelForCurrentWeek(widget.menu.key),
    );
    final existingImg = widget.menu.imageUrl?.trim() ?? '';
    if (isDataUriImage(existingImg)) {
      _uploadedDataUri = existingImg;
      _imageUrlCtrl = TextEditingController();
    } else {
      _imageUrlCtrl = TextEditingController(text: existingImg);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _dayLabelCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadPhoto() async {
    setState(() {
      _uploading = true;
      _errorText = null;
    });
    try {
      final dataUri = await ref
          .read(imageUploadServiceProvider)
          .pickAndUploadMenuPhoto(widget.menu.key);
      if (!mounted) return;
      if (dataUri != null) {
        setState(() {
          _uploadedDataUri = dataUri;
          _imageUrlCtrl.clear();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _errorText = 'Nama lauk utama wajib diisi.');
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final rawUrl = _effectiveImageUrl;
      final updated = widget.menu.copyWith(
        title: title,
        description: _descCtrl.text.trim(),
        dayLabel: _dayLabelCtrl.text.trim().isNotEmpty
            ? _dayLabelCtrl.text.trim()
            : weekdayLabelForCurrentWeek(widget.menu.key),
        imageUrl: rawUrl.isNotEmpty ? rawUrl : null,
        clearImage: rawUrl.isEmpty,
      );
      await ref
          .read(databaseServiceProvider)
          .setDayMenu(widget.menu.key, updated);
      await recordAdminAuditLog(
        ref,
        action: 'menu_updated',
        category: 'menu',
        summary: 'Ubah menu ${widget.menu.name} menjadi "$title"',
        targetId: widget.menu.key,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Gagal menyimpan menu: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ubah menu ${widget.menu.name}',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Photo preview + upload button
              Row(
                children: [
                  _MenuThumbnail(imageUrl: _effectiveImageUrl, size: 78),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: (_uploading || _saving)
                                  ? null
                                  : _uploadPhoto,
                              icon: _uploading
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.upload_rounded,
                                      size: 16,
                                    ),
                              label: Text(
                                _uploading ? 'Memproses...' : 'Upload foto',
                              ),
                            ),
                            if (_effectiveImageUrl.isNotEmpty)
                              TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() {
                                          _uploadedDataUri = null;
                                          _imageUrlCtrl.clear();
                                        }),
                                child: const Text('Hapus foto'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _uploadedDataUri != null
                              ? 'Foto lokal siap disimpan (terkompresi otomatis).'
                              : 'Foto lauk akan muncul di Home & Order siswa.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: _uploadedDataUri != null
                                ? const Color(0xFF15803D)
                                : AppColors.inkVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              TextField(
                controller: _titleCtrl,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Lauk utama',
                  hintText: 'Contoh: Ayam Telor Asin',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descCtrl,
                enabled: !_saving,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Rincian lauk & pendamping',
                  hintText: 'Contoh: Nasi Liwet, Ayam Goreng, Tempe, Sambal',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _dayLabelCtrl,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Label tanggal (opsional)',
                  hintText: 'Contoh: Senin, 7 Des',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _imageUrlCtrl,
                enabled: !_saving,
                onChanged: (v) => setState(() {
                  if (v.trim().isNotEmpty) _uploadedDataUri = null;
                }),
                decoration: const InputDecoration(
                  labelText: 'Atau tempel URL foto (opsional)',
                  hintText: 'https://...',
                ),
              ),

              if (_errorText != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorText!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: (_saving || _uploading) ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan menu'),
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

/// Dialog tambah / edit template di Bank Template Lauk.
class _MenuTemplateDialog extends ConsumerStatefulWidget {
  final MenuTemplate? existing;

  const _MenuTemplateDialog({this.existing});

  @override
  ConsumerState<_MenuTemplateDialog> createState() =>
      _MenuTemplateDialogState();
}

class _MenuTemplateDialogState extends ConsumerState<_MenuTemplateDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _imageUrlCtrl;
  String? _uploadedDataUri;

  bool _uploading = false;
  bool _saving = false;
  String? _errorText;

  String get _effectiveImageUrl {
    if (_uploadedDataUri != null && _uploadedDataUri!.isNotEmpty) {
      return _uploadedDataUri!;
    }
    return _imageUrlCtrl.text.trim();
  }

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    final existingImg = widget.existing?.imageUrl?.trim() ?? '';
    if (isDataUriImage(existingImg)) {
      _uploadedDataUri = existingImg;
      _imageUrlCtrl = TextEditingController();
    } else {
      _imageUrlCtrl = TextEditingController(text: existingImg);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadPhoto() async {
    setState(() {
      _uploading = true;
      _errorText = null;
    });
    try {
      final slug = _titleCtrl.text.trim().isNotEmpty
          ? _titleCtrl.text.trim().toLowerCase()
          : 'template';
      final dataUri = await ref
          .read(imageUploadServiceProvider)
          .pickAndUploadMenuPhoto(slug);
      if (!mounted) return;
      if (dataUri != null) {
        setState(() {
          _uploadedDataUri = dataUri;
          _imageUrlCtrl.clear();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _errorText = 'Nama lauk utama wajib diisi.');
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final rawUrl = _effectiveImageUrl;
      final tpl = MenuTemplate(
        id: widget.existing?.id ?? '',
        title: title,
        description: _descCtrl.text.trim(),
        imageUrl: rawUrl.isNotEmpty ? rawUrl : null,
        createdAt: widget.existing?.createdAt ?? DateTime.now(),
      );
      await ref.read(databaseServiceProvider).saveMenuTemplate(tpl);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Gagal menyimpan template: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit ? 'Ubah template lauk' : 'Tambah template lauk',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _MenuThumbnail(imageUrl: _effectiveImageUrl, size: 78),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed:
                                  (_uploading || _saving) ? null : _uploadPhoto,
                              icon: _uploading
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.upload_rounded, size: 16),
                              label: Text(
                                _uploading ? 'Memproses...' : 'Upload foto',
                              ),
                            ),
                            if (_effectiveImageUrl.isNotEmpty)
                              TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() {
                                          _uploadedDataUri = null;
                                          _imageUrlCtrl.clear();
                                        }),
                                child: const Text('Hapus'),
                              ),
                          ],
                        ),
                        if (_uploadedDataUri != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Foto lokal siap disimpan (terkompresi otomatis).',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: const Color(0xFF15803D),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _titleCtrl,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Nama lauk utama',
                  hintText: 'Contoh: Ayam Bakar Madu',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descCtrl,
                enabled: !_saving,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Rincian lauk & pendamping',
                  hintText: 'Contoh: Nasi Putih, Ayam Bakar, Lalapan, Sambal',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _imageUrlCtrl,
                enabled: !_saving,
                onChanged: (v) => setState(() {
                  if (v.trim().isNotEmpty) _uploadedDataUri = null;
                }),
                decoration: const InputDecoration(
                  labelText: 'Atau tempel URL foto (opsional)',
                  hintText: 'https://...',
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorText!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: (_saving || _uploading) ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(isEdit ? 'Simpan perubahan' : 'Simpan template'),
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
