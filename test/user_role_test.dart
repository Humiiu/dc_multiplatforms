// Tests for AppUser 3-role serialization (user / admin / owner) used by Web Admin & Super Owner.
import 'package:flutter_test/flutter_test.dart';
import 'package:dc_multiplatforms/models/user.dart';

void main() {
  group('UserRoleExtension', () {
    test('fromLabel maps admin and owner roles properly', () {
      expect(UserRoleExtension.fromLabel('admin'), UserRole.admin);
      expect(UserRoleExtension.fromLabel('owner'), UserRole.owner);
    });

    test('fromLabel is case-insensitive', () {
      expect(UserRoleExtension.fromLabel('Admin'), UserRole.admin);
      expect(UserRoleExtension.fromLabel('ADMIN'), UserRole.admin);
      expect(UserRoleExtension.fromLabel('Owner'), UserRole.owner);
      expect(UserRoleExtension.fromLabel('OWNER'), UserRole.owner);
    });

    test('fromLabel defaults unknown/null to user', () {
      expect(UserRoleExtension.fromLabel(null), UserRole.user);
      expect(UserRoleExtension.fromLabel('guest'), UserRole.user);
      expect(UserRoleExtension.fromLabel(''), UserRole.user);
    });

    test('label roundtrip', () {
      expect(UserRole.user.label, 'user');
      expect(UserRole.admin.label, 'admin');
      expect(UserRole.owner.label, 'owner');
    });
  });

  group('AppUser role serialization', () {
    AppUser user({
      UserRole role = UserRole.user,
      String? roleKey,
    }) {
      final finalRoleKey = roleKey ?? role.label;
      final map = <String, dynamic>{
        'username': 'budi',
        'phone': '+628999107194',
        'name': 'Budi',
        'jurusan': 'RPL',
        'kelas': 'XI',
        'createdAt': 0,
        'role': finalRoleKey,
      };
      return AppUser.fromMap('uid1', map);
    }

    test('fromMap reads admin and owner roles', () {
      expect(user(roleKey: 'admin').role, UserRole.admin);
      expect(user(roleKey: 'owner').role, UserRole.owner);
    });

    test('fromMap defaults missing role to user', () {
      final map = <String, dynamic>{
        'username': 'budi',
        'phone': '+628999107194',
        'name': 'Budi',
        'jurusan': 'RPL',
        'kelas': 'XI',
        'createdAt': 0,
      };
      expect(AppUser.fromMap('uid1', map).role, UserRole.user);
    });

    test('toMap persists role', () {
      final u = AppUser(
        uid: 'uid1',
        username: 'budi',
        phone: '+628999107194',
        name: 'Budi',
        jurusan: Jurusan.rpl,
        kelas: Kelas.xii,
        role: UserRole.owner,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
      expect(u.toMap()['role'], 'owner');
    });

    test('toMap defaults to user role label when not set', () {
      final u = user();
      expect(u.toMap()['role'], 'user');
    });

    test('isAdmin and isOwner getters', () {
      expect(user(role: UserRole.owner).isOwner, isTrue);
      expect(user(role: UserRole.owner).isAdmin, isTrue);
      expect(user(role: UserRole.admin).isOwner, isFalse);
      expect(user(role: UserRole.admin).isAdmin, isTrue);
      expect(user().isOwner, isFalse);
      expect(user().isAdmin, isFalse);
    });

    test('copyWith preserves role when not overridden and updates when set', () {
      final admin = user(role: UserRole.admin);
      expect(admin.copyWith(name: 'X').role, UserRole.admin);
      expect(admin.copyWith(role: UserRole.owner).role, UserRole.owner);
      expect(admin.copyWith(role: UserRole.user).role, UserRole.user);
    });
  });
}
