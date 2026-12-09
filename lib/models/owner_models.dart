import '../core/constants.dart';
import '../core/order_validator.dart';

/// Kategori pengeluaran operasional dapur.
const List<String> expenseCategories = [
  'Bahan baku',
  'Kemasan',
  'Gas & operasional',
  'Lainnya',
];

/// Catatan pengeluaran modal dapur (`/expenses/{id}`).
class KitchenExpense {
  final String id;
  final String title;
  final String category;
  final int amount;
  final String weekKey; // YYYY-MM-DD (tanggal Senin minggu berjalan)
  final String weekLabel; // contoh: "Desember, Minggu 2"
  final String note;
  final String createdBy;
  final DateTime createdAt;

  const KitchenExpense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.weekKey,
    required this.weekLabel,
    this.note = '',
    this.createdBy = '',
    required this.createdAt,
  });

  factory KitchenExpense.fromMap(String id, Map<dynamic, dynamic> map) {
    final createdMs = (map['createdAt'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    return KitchenExpense(
      id: id,
      title: ((map['title'] ?? '') as String).trim(),
      category: ((map['category'] ?? 'Bahan baku') as String).trim(),
      amount: ((map['amount'] ?? 0) as num).toInt(),
      weekKey: ((map['weekKey'] ?? '') as String).trim(),
      weekLabel: ((map['weekLabel'] ?? '') as String).trim(),
      note: ((map['note'] ?? '') as String).trim(),
      createdBy: ((map['createdBy'] ?? '') as String).trim(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs),
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'category': category.trim(),
        'amount': amount,
        'weekKey': weekKey,
        'weekLabel': weekLabel,
        'note': note.trim(),
        'createdBy': createdBy,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };
}

/// Catatan aktivitas operasional & Super Owner (`/audit_logs/{id}`).
class AuditLogEntry {
  final String id;
  final String action; // e.g. order_approved, menu_updated, role_changed
  final String category; // pesanan, menu, finansial, akun, pengaturan
  final String actorUid;
  final String actorName;
  final String actorRole; // admin / owner
  final String summary;
  final String targetId;
  final DateTime createdAt;

  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.category,
    required this.actorUid,
    required this.actorName,
    required this.actorRole,
    required this.summary,
    this.targetId = '',
    required this.createdAt,
  });

  factory AuditLogEntry.fromMap(String id, Map<dynamic, dynamic> map) {
    final createdMs = (map['createdAt'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    return AuditLogEntry(
      id: id,
      action: ((map['action'] ?? 'activity') as String).trim(),
      category: ((map['category'] ?? 'pesanan') as String).trim(),
      actorUid: ((map['actorUid'] ?? '') as String).trim(),
      actorName: ((map['actorName'] ?? 'Admin') as String).trim(),
      actorRole: ((map['actorRole'] ?? 'admin') as String).trim(),
      summary: ((map['summary'] ?? '') as String).trim(),
      targetId: ((map['targetId'] ?? '') as String).trim(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs),
    );
  }

  Map<String, dynamic> toMap() => {
        'action': action,
        'category': category,
        'actorUid': actorUid,
        'actorName': actorName,
        'actorRole': actorRole,
        'summary': summary,
        if (targetId.isNotEmpty) 'targetId': targetId,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };
}

/// Pengaturan bisnis katering yang dikelola Super Owner (`/settings/business`).
class BusinessSettings {
  final String adminWhatsApp;
  final int pricePerBox;
  final int maxPayLaterLimit;
  final String cutoffTime; // HH:mm
  final int autoLockMinutes;
  final DateTime? updatedAt;

  const BusinessSettings({
    this.adminWhatsApp = AppConstants.adminWhatsApp,
    this.pricePerBox = OrderValidator.pricePerDay,
    this.maxPayLaterLimit = OrderValidator.maxDebtLimit,
    this.cutoffTime = '21:30',
    this.autoLockMinutes = 5,
    this.updatedAt,
  });

  factory BusinessSettings.fromMap(Map<dynamic, dynamic> map) {
    final updatedMs = (map['updatedAt'] as num?)?.toInt();
    return BusinessSettings(
      adminWhatsApp: ((map['adminWhatsApp'] ?? AppConstants.adminWhatsApp)
              as String)
          .trim(),
      pricePerBox: ((map['pricePerBox'] ?? OrderValidator.pricePerDay) as num)
          .toInt(),
      maxPayLaterLimit:
          ((map['maxPayLaterLimit'] ?? OrderValidator.maxDebtLimit) as num)
              .toInt(),
      cutoffTime: ((map['cutoffTime'] ?? '21:30') as String).trim(),
      autoLockMinutes: ((map['autoLockMinutes'] ?? 5) as num).toInt().clamp(1, 60),
      updatedAt: updatedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(updatedMs)
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'adminWhatsApp': adminWhatsApp.trim(),
        'pricePerBox': pricePerBox,
        'maxPayLaterLimit': maxPayLaterLimit,
        'cutoffTime': cutoffTime.trim(),
        'autoLockMinutes': autoLockMinutes,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };

  BusinessSettings copyWith({
    String? adminWhatsApp,
    int? pricePerBox,
    int? maxPayLaterLimit,
    String? cutoffTime,
    int? autoLockMinutes,
  }) =>
      BusinessSettings(
        adminWhatsApp: adminWhatsApp ?? this.adminWhatsApp,
        pricePerBox: pricePerBox ?? this.pricePerBox,
        maxPayLaterLimit: maxPayLaterLimit ?? this.maxPayLaterLimit,
        cutoffTime: cutoffTime ?? this.cutoffTime,
        autoLockMinutes: autoLockMinutes ?? this.autoLockMinutes,
        updatedAt: DateTime.now(),
      );
}

/// Konfigurasi kunci layar privasi Owner (`/settings/ownerAuth`).
class OwnerLockConfig {
  final bool enabled;
  final String passwordHash;
  final DateTime? updatedAt;

  const OwnerLockConfig({
    this.enabled = false,
    this.passwordHash = '',
    this.updatedAt,
  });

  bool get isConfigured => enabled && passwordHash.isNotEmpty;

  factory OwnerLockConfig.fromMap(Map<dynamic, dynamic> map) {
    final updatedMs = (map['updatedAt'] as num?)?.toInt();
    return OwnerLockConfig(
      enabled: (map['enabled'] as bool?) ?? false,
      passwordHash: ((map['passwordHash'] ?? '') as String).trim(),
      updatedAt: updatedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(updatedMs)
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'passwordHash': passwordHash,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };
}
