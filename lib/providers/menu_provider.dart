import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/menu.dart';
import '../services/database_service.dart';
import '../ui/demo_state.dart';
import '../ui/home_page.dart';

/// Parse raw map dari node `/menus` menjadi list 5 hari Senin–Jumat
/// dengan fallback ke default menu bila sebagian hari belum diisi.
List<CateringDayMenu> parseWeeklyMenuMap(Map<String, dynamic> rawMap) {
  if (rawMap.isEmpty) {
    return CateringDayMenu.defaultWeeklyMenu;
  }

  const dayOrder = ['senin', 'selasa', 'rabu', 'kamis', 'jumat'];
  final menus = <CateringDayMenu>[];

  for (final day in dayOrder) {
    if (rawMap.containsKey(day)) {
      final val = rawMap[day];
      if (val is Map) {
        if (val.containsKey('title') || val.containsKey('name')) {
          menus.add(CateringDayMenu.fromMap(day, val));
        } else if (val.values.isNotEmpty && val.values.first is Map) {
          menus.add(CateringDayMenu.fromMap(day, val.values.first as Map));
        } else {
          menus.add(_findDefaultMenu(day));
        }
      } else {
        menus.add(_findDefaultMenu(day));
      }
    } else {
      menus.add(_findDefaultMenu(day));
    }
  }

  return menus;
}

/// Provider data menu mingguan real-time dari Firebase Realtime Database.
/// Menggunakan fallback ke menu default jika database belum terisi atau offline.
final weeklyMenuProvider = StreamProvider<List<CateringDayMenu>>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(CateringDayMenu.defaultWeeklyMenu);
  }
  final db = ref.watch(databaseServiceProvider);
  return db.watchWeeklyMenu().map(parseWeeklyMenuMap);
});

CateringDayMenu _findDefaultMenu(String dayKey) {
  return CateringDayMenu.defaultWeeklyMenu.firstWhere(
    (m) => m.key == dayKey.toLowerCase(),
    orElse: () => CateringDayMenu(
      key: dayKey,
      name: dayKey,
      dayLabel: dayKey,
      title: 'Menu $dayKey',
      description: 'Paket Katering Lengkap',
    ),
  );
}

/// Provider HomeMenuItem untuk carousel di HomePage
final homeMenuItemsProvider = Provider<List<HomeMenuItem>>((ref) {
  final asyncMenus = ref.watch(weeklyMenuProvider);
  final menus = asyncMenus.value ?? CateringDayMenu.defaultWeeklyMenu;

  return menus.map((m) {
    return HomeMenuItem(
      dayLabel: m.dayLabel,
      title: m.title,
      subtitle: m.description,
      image: m.imageUrl,
    );
  }).toList();
});

/// Provider daftar hari untuk OrderPage
final orderDaysProvider = Provider<List<DemoDay>>((ref) {
  final asyncMenus = ref.watch(weeklyMenuProvider);
  final menus = asyncMenus.value ?? CateringDayMenu.defaultWeeklyMenu;

  return menus.map((m) {
    return DemoDay(
      key: m.key,
      name: m.name,
      menu: m.description,
      title: m.title,
      dayLabel: m.dayLabel,
      imageUrl: m.imageUrl,
      price: m.price,
    );
  }).toList();
});
