/// Model menu catering harian Dian Catering.
class MenuItem {
  final String id;
  final String name;
  final int price; // dalam Rupiah (flat Rp 20.000)
  final String? imageUrl;

  MenuItem({
    required this.id,
    required this.name,
    required this.price,
    this.imageUrl,
  });

  factory MenuItem.fromMap(String id, Map<dynamic, dynamic> map) => MenuItem(
        id: id,
        name: (map['name'] ?? map['title'] ?? '') as String,
        price: ((map['price'] ?? 20000) as num).toInt(),
        imageUrl: map['imageUrl'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'price': price,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };
}

/// Model menu per hari untuk carousel Home dan pilihan Order
class CateringDayMenu {
  final String key; // 'senin', 'selasa', 'rabu', 'kamis', 'jumat'
  final String name; // 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat'
  final String dayLabel; // 'Senin, 27 Okt'
  final String title; // 'Ayam Telor Asin'
  final String description; // 'Nasi Liwet, Ayam Goreng, Tempe-Goreng, Sambal'
  final int price; // default Rp 20.000
  final String? imageUrl;
  final bool isAvailable;

  const CateringDayMenu({
    required this.key,
    required this.name,
    required this.dayLabel,
    required this.title,
    required this.description,
    this.price = 20000,
    this.imageUrl,
    this.isAvailable = true,
  });

  factory CateringDayMenu.fromMap(String key, Map<dynamic, dynamic> map) {
    final dayNames = {
      'senin': 'Senin',
      'selasa': 'Selasa',
      'rabu': 'Rabu',
      'kamis': 'Kamis',
      'jumat': 'Jumat',
    };
    final normalizedKey = key.toLowerCase();
    final canonicalDayName = dayNames[normalizedKey] ?? key;
    final rawTitle = (map['title'] as String?)?.trim();
    final rawName = (map['name'] as String?)?.trim();
    final rawDayLabel = (map['dayLabel'] as String?)?.trim();
    final hasExplicitTitle = rawTitle != null && rawTitle.isNotEmpty;

    // Jika `title` tidak ada (format RTDB: { name: "Ayam Goreng Mentega" }),
    // maka `name` pada map adalah nama makanan, bukan nama hari.
    final name = (hasExplicitTitle && rawName != null && rawName.isNotEmpty)
        ? rawName
        : canonicalDayName;
    final dayLabel = (rawDayLabel != null && rawDayLabel.isNotEmpty)
        ? rawDayLabel
        : name;
    final title = hasExplicitTitle
        ? rawTitle
        : ((rawName != null && rawName.isNotEmpty) ? rawName : 'Menu $name');
    final description =
        ((map['description'] ?? map['menu'] ?? map['subtitle'] ?? '') as String)
            .trim();
    final price = ((map['price'] ?? 20000) as num).toInt();
    final imageUrl = map['imageUrl'] as String?;
    final isAvailable = (map['isAvailable'] as bool?) ?? true;

    return CateringDayMenu(
      key: normalizedKey,
      name: name,
      dayLabel: dayLabel,
      title: title,
      description: description,
      price: price,
      imageUrl: imageUrl,
      isAvailable: isAvailable,
    );
  }

  Map<String, dynamic> toMap() => {
        'key': key,
        'name': name,
        'dayLabel': dayLabel,
        'title': title,
        'description': description,
        'price': price,
        if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
        'isAvailable': isAvailable,
      };

  CateringDayMenu copyWith({
    String? key,
    String? name,
    String? dayLabel,
    String? title,
    String? description,
    int? price,
    String? imageUrl,
    bool clearImage = false,
    bool? isAvailable,
  }) =>
      CateringDayMenu(
        key: key ?? this.key,
        name: name ?? this.name,
        dayLabel: dayLabel ?? this.dayLabel,
        title: title ?? this.title,
        description: description ?? this.description,
        price: price ?? this.price,
        imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
        isAvailable: isAvailable ?? this.isAvailable,
      );

  static List<CateringDayMenu> get defaultWeeklyMenu => const [
        CateringDayMenu(
          key: 'senin',
          name: 'Senin',
          dayLabel: 'Senin, 27 Okt',
          title: 'Ayam Telor Asin',
          description: 'Nasi Liwet, Ayam Goreng, Tempe-Goreng, Sambal',
          price: 20000,
        ),
        CateringDayMenu(
          key: 'selasa',
          name: 'Selasa',
          dayLabel: 'Selasa, 28 Okt',
          title: 'Mie Chili Oil',
          description: 'Ayam Telur Asin, Martabak tahu, Kacang panjang',
          price: 20000,
        ),
        CateringDayMenu(
          key: 'rabu',
          name: 'Rabu',
          dayLabel: 'Rabu, 29 Okt',
          title: 'Ayam Hot Lava',
          description: 'Ayam HotLava, Tahu Krispi, Timun',
          price: 20000,
        ),
        CateringDayMenu(
          key: 'kamis',
          name: 'Kamis',
          dayLabel: 'Kamis, 30 Okt',
          title: 'Ayam Teriyaki',
          description: 'Ayam Teriyaki, Nasi, Sayuran, Wijen',
          price: 20000,
        ),
        CateringDayMenu(
          key: 'jumat',
          name: 'Jumat',
          dayLabel: 'Jumat, 31 Okt',
          title: 'Nasi Goreng Spesial',
          description: 'Nasi Goreng Spesial, Telur, Ayam Suwir, Kerupuk',
          price: 20000,
        ),
      ];
}

/// Template lauk tersimpan di Bank Template (`/menu_templates/{id}`)
/// agar admin dapat melakukan rolling menu mingguan dengan 1 klik.
class MenuTemplate {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final DateTime createdAt;

  const MenuTemplate({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.createdAt,
  });

  factory MenuTemplate.fromMap(String id, Map<dynamic, dynamic> map) {
    final createdMs = (map['createdAt'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final rawImg = (map['imageUrl'] as String?)?.trim();
    return MenuTemplate(
      id: id,
      title: ((map['title'] ?? map['name'] ?? '') as String).trim(),
      description: ((map['description'] ?? '') as String).trim(),
      imageUrl: (rawImg != null && rawImg.isNotEmpty) ? rawImg : null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs),
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'description': description.trim(),
        if (imageUrl != null && imageUrl!.trim().isNotEmpty)
          'imageUrl': imageUrl!.trim(),
        'createdAt': createdAt.millisecondsSinceEpoch,
      };
}
