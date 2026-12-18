/// The 9 logbook distribution categories defined for MaintDeck.
enum LogbookDistributionCategory {
  projectWebApp(
    title: 'Project Web/Aplikasi',
    shortTitle: 'Project Web/Aplikasi',
    subtitle: 'Pengembangan, analisis kode, UI, API, & bugfix sistem web/aplikasi',
  ),
  serverToolsAnalysis(
    title: 'Tugas Analisis Tools yang akan dipakai di Server',
    shortTitle: 'Analisis Tools Server',
    subtitle: 'Riset, evaluasi, uji coba, & pembandingan tools operasional server',
  ),
  serverDeployment(
    title: 'Tugas Deployment di Server',
    shortTitle: 'Deployment Server',
    subtitle: 'Deploy aplikasi, Docker, Nginx/Apache, CI/CD pipeline, & SSL',
  ),
  printerSupport(
    title: 'Perbaikan Printer (Support)',
    shortTitle: 'Perbaikan Printer',
    subtitle: 'Troubleshooting printer, tinta/toner, paper jam, driver, & scanner',
  ),
  networkSupport(
    title: 'Pengecekan/Perbaikan Router/Instalasi Jaringan (Support)',
    shortTitle: 'Router & Jaringan',
    subtitle: 'Konfigurasi router/AP, Wi-Fi, LAN/VLAN, crimping kabel, & koneksi',
  ),
  softwareSupport(
    title: 'Perbaikan Instalasi atau Konfigurasi Software (Support)',
    shortTitle: 'Instalasi & Software',
    subtitle: 'Install/setting aplikasi kantor, OS Windows, driver, & troubleshooting',
  ),
  serverEscalationInfra(
    title: 'Tugas Eskalasi dan Infrastruktur Server',
    shortTitle: 'Eskalasi & Infra Server',
    subtitle: 'Eskalasi insiden, VM/Proxmox, backup/storage, firewall, & ruang server',
  ),
  companyDivisionSupport(
    title: 'Tugas Bantu Divisi lain/Kegiatan PT (UPK, Takziah, Festival)',
    shortTitle: 'Bantu Divisi & Kegiatan PT',
    subtitle: 'Dukungan lintas divisi, UPK, takziah, festival, & operasional acara PT',
  ),
  hardwarePcLaptop(
    title: 'Tugas Analisis/Penambahan Hardware PC atau Laptop',
    shortTitle: 'Hardware PC / Laptop',
    subtitle: 'Analisis spesifikasi, upgrade RAM/SSD, penggantian komponen PC & laptop',
  );

  const LogbookDistributionCategory({
    required this.title,
    required this.shortTitle,
    required this.subtitle,
  });

  final String title;
  final String shortTitle;
  final String subtitle;

  bool get isWebProject => this == LogbookDistributionCategory.projectWebApp;

  static LogbookDistributionCategory? fromNameOrNull(String? name) {
    if (name == null || name.isEmpty) return null;
    for (final value in LogbookDistributionCategory.values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// Definition of a Web/Application system for grouping `Project Web/Aplikasi` activities.
class WebAppSystemDefinition {
  const WebAppSystemDefinition({
    required this.id,
    required this.name,
    this.keywords = const [],
    this.description = '',
  });

  final String id;
  final String name;
  final List<String> keywords;
  final String description;

  /// Effective lowercase matching terms including the system's own name.
  List<String> get effectiveKeywords {
    final set = <String>{};
    final normalizedName = name.trim().toLowerCase();
    if (normalizedName.isNotEmpty) {
      set.add(normalizedName);
    }
    for (final k in keywords) {
      final cleaned = k.trim().toLowerCase();
      if (cleaned.isNotEmpty) {
        set.add(cleaned);
      }
    }
    return set.toList();
  }

  WebAppSystemDefinition copyWith({
    String? id,
    String? name,
    List<String>? keywords,
    String? description,
  }) {
    return WebAppSystemDefinition(
      id: id ?? this.id,
      name: name ?? this.name,
      keywords: keywords ?? this.keywords,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'keywords': keywords,
      'description': description,
    };
  }

  factory WebAppSystemDefinition.fromJson(Map<String, dynamic> json) {
    final rawKeywords = json['keywords'] as List<dynamic>? ?? [];
    return WebAppSystemDefinition(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      keywords: rawKeywords.map((e) => e.toString()).toList(),
      description: json['description'] as String? ?? '',
    );
  }
}

/// A single screened activity line extracted from a daily logbook entry.
class DistributedActivityItem {
  const DistributedActivityItem({
    required this.itemKey,
    required this.entryId,
    required this.date,
    required this.activity,
    this.dateNote,
    this.category,
    this.systemName,
    this.isManualOverride = false,
  });

  final String itemKey;
  final String entryId;
  final DateTime date;
  final String activity;
  final String? dateNote;
  final LogbookDistributionCategory? category;
  final String? systemName;
  final bool isManualOverride;

  String get calendarDateKey {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// Activities grouped under a specific Web/Application system.
class WebSystemDistributionBucket {
  const WebSystemDistributionBucket({
    required this.systemName,
    required this.items,
    this.definition,
    this.isAutoDetected = false,
  });

  final String systemName;
  final List<DistributedActivityItem> items;
  final WebAppSystemDefinition? definition;
  final bool isAutoDetected;

  int get totalActivities => items.length;

  int get uniqueDatesCount =>
      items.map((e) => e.calendarDateKey).toSet().length;
}

/// Activities grouped under one of the 9 distribution categories.
class CategoryDistributionBucket {
  const CategoryDistributionBucket({
    required this.category,
    required this.items,
  });

  final LogbookDistributionCategory category;
  final List<DistributedActivityItem> items;

  int get totalActivities => items.length;

  int get uniqueDatesCount =>
      items.map((e) => e.calendarDateKey).toSet().length;
}

/// Full screening result across all daily logbook entries.
class LogbookDistributionSummary {
  const LogbookDistributionSummary({
    required this.bucketsByCategory,
    required this.webSystemBuckets,
    required this.uncategorizedItems,
    required this.totalLogbookDates,
    required this.totalActivities,
  });

  final Map<LogbookDistributionCategory, CategoryDistributionBucket>
  bucketsByCategory;
  final List<WebSystemDistributionBucket> webSystemBuckets;
  final List<DistributedActivityItem> uncategorizedItems;
  final int totalLogbookDates;
  final int totalActivities;

  CategoryDistributionBucket bucketFor(LogbookDistributionCategory category) {
    return bucketsByCategory[category] ??
        CategoryDistributionBucket(category: category, items: const []);
  }

  int get categorizedActivities => totalActivities - uncategorizedItems.length;

  int get activeCategoryCount => LogbookDistributionCategory.values
      .where((c) => bucketFor(c).totalActivities > 0)
      .length;
}
