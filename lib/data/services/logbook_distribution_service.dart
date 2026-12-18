import 'package:intl/intl.dart';

import '../../domain/models/daily_logbook_entry.dart';
import '../../domain/models/logbook_distribution.dart';

/// Screens every activity line from daily logbook entries into the 9 distribution
/// categories, routing `Project Web/Aplikasi` items into individual system buckets
/// and keeping them separate from the other 8 operational/support categories.
class LogbookDistributionService {
  static const String fallbackWebSystemName = 'Sistem / Web Lainnya';
  static const String webOverridePrefix = 'web:';
  static final DateFormat _shortDateFmt = DateFormat('dd/MM/yy');

  static const Set<String> _systemStopwords = {
    'yang',
    'untuk',
    'pada',
    'di',
    'ke',
    'dari',
    'dan',
    'atau',
    'dengan',
    'ini',
    'itu',
    'baru',
    'lama',
    'web',
    'website',
    'aplikasi',
    'sistem',
    'project',
    'internal',
    'perusahaan',
    'kantor',
    'utama',
    'harian',
    'bagian',
    'fitur',
    'modul',
    'halaman',
    'menu',
    'data',
    'server',
    'jaringan',
    'komputer',
    'operasi',
    'windows',
    'linux',
  };

  /// Well-known default system definitions that match common enterprise/intern systems
  /// unless the user has customized/defined their own list.
  static const List<WebAppSystemDefinition> defaultWebSystems = [
    WebAppSystemDefinition(
      id: 'sys_cpb',
      name: 'CPB',
      keywords: ['cpb'],
      description: 'Sistem CPB',
    ),
    WebAppSystemDefinition(
      id: 'sys_qms',
      name: 'QMS',
      keywords: ['qms'],
      description: 'Quality Management System (QMS)',
    ),
    WebAppSystemDefinition(
      id: 'sys_hris',
      name: 'HRIS',
      keywords: ['hris'],
      description: 'Human Resource Information System (HRIS)',
    ),
    WebAppSystemDefinition(
      id: 'sys_rnd',
      name: 'R&D',
      keywords: ['r&d', 'rnd'],
      description: 'Sistem Research & Development (R&D)',
    ),
  ];

  /// Builds a stable key for manual override lookup of a specific activity line.
  static String buildItemKey(DateTime date, String activity) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    final norm = activity.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return '$y-$m-$d|$norm';
  }

  /// Encodes a manual override targeting a specific Web/App system.
  static String encodeWebSystemOverride(String systemName) =>
      '$webOverridePrefix${systemName.trim()}';

  /// Screens all [dailyLogs] and returns grouped distribution buckets.
  LogbookDistributionSummary buildDistribution({
    required List<DailyLogbookEntry> dailyLogs,
    List<WebAppSystemDefinition> configuredSystems = const [],
    Map<String, String> manualOverrides = const {},
  }) {
    final effectiveSystems = configuredSystems.isNotEmpty
        ? configuredSystems
        : defaultWebSystems;

    final itemsByCategory =
        <LogbookDistributionCategory, List<DistributedActivityItem>>{
          for (final cat in LogbookDistributionCategory.values) cat: [],
        };
    final itemsByWebSystem = <String, List<DistributedActivityItem>>{};
    final definitionByLowerName = <String, WebAppSystemDefinition>{};

    // Pre-register every configured system so the full system list always shows up.
    for (final sys in effectiveSystems) {
      final cleanName = sys.name.trim();
      if (cleanName.isEmpty) continue;
      itemsByWebSystem.putIfAbsent(cleanName, () => []);
      definitionByLowerName[cleanName.toLowerCase()] = sys;
    }

    final uncategorized = <DistributedActivityItem>[];
    final uniqueLogDates = <String>{};
    var totalActivities = 0;

    // Sort logs newest-first so distributed lists are naturally newest-first by default.
    final sortedLogs = [...dailyLogs]..sort((a, b) => b.date.compareTo(a.date));

    for (final entry in sortedLogs) {
      final dateKey = _dateKey(entry.date);
      if (entry.activities.any((a) => a.trim().isNotEmpty)) {
        uniqueLogDates.add(dateKey);
      }

      for (final rawActivity in entry.activities) {
        final activity = rawActivity.trim();
        if (activity.isEmpty || activity == '-') continue;
        totalActivities++;

        final itemKey = buildItemKey(entry.date, activity);
        final overrideRaw = manualOverrides[itemKey];

        LogbookDistributionCategory? matchedCategory;
        String? matchedSystemName;
        var isOverride = false;

        if (overrideRaw != null && overrideRaw.trim().isNotEmpty) {
          isOverride = true;
          if (overrideRaw == 'uncategorized') {
            matchedCategory = null;
          } else if (overrideRaw.startsWith(webOverridePrefix)) {
            matchedCategory = LogbookDistributionCategory.projectWebApp;
            final customSys = overrideRaw
                .substring(webOverridePrefix.length)
                .trim();
            matchedSystemName = customSys.isEmpty
                ? fallbackWebSystemName
                : customSys;
          } else {
            matchedCategory = LogbookDistributionCategory.fromNameOrNull(
              overrideRaw,
            );
          }
        } else {
          final classified = _classifyActivity(activity, effectiveSystems);
          matchedCategory = classified.category;
          matchedSystemName = classified.systemName;
        }

        final item = DistributedActivityItem(
          itemKey: itemKey,
          entryId: entry.id,
          date: entry.date,
          dateNote: entry.dateNote,
          activity: activity,
          category: matchedCategory,
          systemName: matchedSystemName,
          isManualOverride: isOverride,
        );

        if (matchedCategory == null) {
          uncategorized.add(item);
        } else if (matchedCategory ==
            LogbookDistributionCategory.projectWebApp) {
          itemsByCategory[matchedCategory]!.add(item);
          final sysKey =
              (matchedSystemName == null || matchedSystemName.trim().isEmpty)
              ? fallbackWebSystemName
              : matchedSystemName.trim();
          // Match existing system casing if already registered.
          final existingKey = itemsByWebSystem.keys.firstWhere(
            (k) => k.toLowerCase() == sysKey.toLowerCase(),
            orElse: () => sysKey,
          );
          itemsByWebSystem.putIfAbsent(existingKey, () => []).add(item);
        } else {
          itemsByCategory[matchedCategory]!.add(item);
        }
      }
    }

    final bucketsByCategory =
        <LogbookDistributionCategory, CategoryDistributionBucket>{
          for (final cat in LogbookDistributionCategory.values)
            cat: CategoryDistributionBucket(
              category: cat,
              items: List.unmodifiable(itemsByCategory[cat]!),
            ),
        };

    final webBuckets = itemsByWebSystem.entries.map((e) {
      final def = definitionByLowerName[e.key.toLowerCase()];
      return WebSystemDistributionBucket(
        systemName: e.key,
        items: List.unmodifiable(e.value),
        definition: def,
        isAutoDetected: def == null && e.key != fallbackWebSystemName,
      );
    }).toList();

    // Sort web systems: highest activity count first, fallback last, then alphabetical.
    webBuckets.sort((a, b) {
      if (a.systemName == fallbackWebSystemName &&
          b.systemName != fallbackWebSystemName) {
        return 1;
      }
      if (b.systemName == fallbackWebSystemName &&
          a.systemName != fallbackWebSystemName) {
        return -1;
      }
      final countCmp = b.totalActivities.compareTo(a.totalActivities);
      if (countCmp != 0) return countCmp;
      return a.systemName.toLowerCase().compareTo(b.systemName.toLowerCase());
    });

    return LogbookDistributionSummary(
      bucketsByCategory: Map.unmodifiable(bucketsByCategory),
      webSystemBuckets: List.unmodifiable(webBuckets),
      uncategorizedItems: List.unmodifiable(uncategorized),
      totalLogbookDates: uniqueLogDates.length,
      totalActivities: totalActivities,
    );
  }

  /// Formats a category's activity list into a clean shareable date-by-date recap.
  String formatRecapText({
    required String heading,
    required List<DistributedActivityItem> items,
    bool newestFirst = false,
  }) {
    if (items.isEmpty) {
      return '$heading\nTotal: 0 kegiatan\n';
    }
    final ordered = [...items]
      ..sort(
        (a, b) =>
            newestFirst ? b.date.compareTo(a.date) : a.date.compareTo(b.date),
      );
    final uniqueDates = ordered.map((e) => e.calendarDateKey).toSet().length;

    final buf = StringBuffer()
      ..writeln(heading)
      ..writeln('Total: ${ordered.length} kegiatan ($uniqueDates tanggal)')
      ..writeln();

    String? currentDate;
    for (final item in ordered) {
      final dLabel = _shortDateFmt.format(item.date);
      if (dLabel != currentDate) {
        if (currentDate != null) buf.writeln();
        buf.writeln(dLabel);
        currentDate = dLabel;
      }
      buf.writeln('- ${item.activity}');
    }

    return buf.toString().trimRight();
  }

  ({LogbookDistributionCategory? category, String? systemName})
  _classifyActivity(
    String activity,
    List<WebAppSystemDefinition> systems,
  ) {
    final lower = activity.toLowerCase();

    // 1. Deployment di Server (must be checked before Project Web/Aplikasi so
    //    "Deploy aplikasi X / panduan deployment QMS" routes to Deployment).
    if (_matchesAny(lower, _deploymentKeywords)) {
      return (
        category: LogbookDistributionCategory.serverDeployment,
        systemName: null,
      );
    }

    // 2. Analisis Tools di Server.
    if (_matchesAny(lower, _serverToolsKeywords)) {
      return (
        category: LogbookDistributionCategory.serverToolsAnalysis,
        systemName: null,
      );
    }

    // 3. Perbaikan Printer (Support).
    if (_matchesAny(lower, _printerKeywords)) {
      return (
        category: LogbookDistributionCategory.printerSupport,
        systemName: null,
      );
    }

    // 4. Pengecekan/Perbaikan Router/Instalasi Jaringan (Support).
    if (_matchesAny(lower, _networkKeywords)) {
      return (
        category: LogbookDistributionCategory.networkSupport,
        systemName: null,
      );
    }

    // 5. Bantu Divisi lain / Kegiatan PT (UPK, Takziah, Festival).
    if (_matchesAny(lower, _companyDivisionKeywords)) {
      return (
        category: LogbookDistributionCategory.companyDivisionSupport,
        systemName: null,
      );
    }

    // 6. Project Web/Aplikasi — checked BEFORE generic server/software/hardware
    //    so web/app engineering tasks stay exclusively in Project Web/Aplikasi
    //    and are ignored by the other 8 categories.
    final matchedConfiguredSystem = _findMatchingConfiguredSystem(
      lower,
      systems,
    );
    final isWebDevSignal = _matchesAny(lower, _webAppKeywords);
    if (matchedConfiguredSystem != null || isWebDevSignal) {
      final systemName =
          matchedConfiguredSystem ??
          _extractSystemNameFromText(activity) ??
          fallbackWebSystemName;
      return (
        category: LogbookDistributionCategory.projectWebApp,
        systemName: systemName,
      );
    }

    // 7. Eskalasi dan Infrastruktur Server.
    if (_matchesAny(lower, _serverInfraKeywords)) {
      return (
        category: LogbookDistributionCategory.serverEscalationInfra,
        systemName: null,
      );
    }

    // 8. Analisis/Penambahan Hardware PC atau Laptop (checked before software
    //    for explicit hardware components like RAM/SSD/PSU/LCD/rakit).
    if (_matchesAny(lower, _hardwareKeywords)) {
      return (
        category: LogbookDistributionCategory.hardwarePcLaptop,
        systemName: null,
      );
    }

    // 9. Perbaikan Instalasi atau Konfigurasi Software (Support).
    if (_matchesAny(lower, _softwareKeywords)) {
      return (
        category: LogbookDistributionCategory.softwareSupport,
        systemName: null,
      );
    }

    return (category: null, systemName: null);
  }

  String? _findMatchingConfiguredSystem(
    String lowerActivity,
    List<WebAppSystemDefinition> systems,
  ) {
    for (final sys in systems) {
      for (final kw in sys.effectiveKeywords) {
        if (_matchesToken(lowerActivity, kw)) {
          return sys.name.trim();
        }
      }
    }
    return null;
  }

  String? _extractSystemNameFromText(String activity) {
    final pattern = RegExp(
      r'\b(?:sistem|aplikasi|project|proyek|web|website|portal)\s+([A-Za-z0-9][A-Za-z0-9&_/-]{1,24})',
      caseSensitive: false,
    );
    for (final match in pattern.allMatches(activity)) {
      var candidate = (match.group(1) ?? '').replaceAll(
        RegExp(r'^[.,:;()\[\]]+|[.,:;()\[\]]+$'),
        '',
      );
      if (candidate.isEmpty) continue;
      if (_systemStopwords.contains(candidate.toLowerCase())) continue;
      // Normalize short acronyms (<= 4 letters) to uppercase (e.g. cpb -> CPB).
      if (candidate.length <= 4 &&
          RegExp(r'^[a-z0-9&]+$').hasMatch(candidate)) {
        candidate = candidate.toUpperCase();
      } else if (candidate == candidate.toLowerCase()) {
        candidate =
            '${candidate[0].toUpperCase()}${candidate.substring(1)}';
      }
      return candidate;
    }
    return null;
  }

  bool _matchesAny(String lowerText, List<String> keywords) {
    for (final kw in keywords) {
      if (_matchesToken(lowerText, kw)) return true;
    }
    return false;
  }

  bool _matchesToken(String lowerText, String keyword) {
    final kw = keyword.trim().toLowerCase();
    if (kw.isEmpty) return false;
    // Multi-word or symbol-bearing phrases can match directly with safe boundary check.
    if (kw.contains(' ') || kw.contains('/') || kw.contains('&')) {
      return lowerText.contains(kw);
    }
    // Single word: use word boundary so e.g. "ram" doesn't match "program" and "lan" doesn't match "halaman".
    final escaped = RegExp.escape(kw);
    return RegExp('(?<![a-z0-9])$escaped(?![a-z0-9])').hasMatch(lowerText);
  }

  String _dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static const List<String> _deploymentKeywords = [
    'deploy',
    'deployment',
    'ci/cd',
    'cicd',
    'pipeline',
    'gitlab runner',
    'github actions',
    'docker',
    'dockerfile',
    'docker compose',
    'container',
    'nginx',
    'apache',
    'reverse proxy',
    'certbot',
    'ssl',
    'pm2',
    'systemd',
    'staging',
    'production',
    'build production',
    'migrasi produksi',
    'publish ke server',
    'hosting',
    'subdomain',
  ];

  static const List<String> _serverToolsKeywords = [
    'analisis tools',
    'analisa tools',
    'analisis tool',
    'analisa tool',
    'riset tools',
    'riset tool',
    'evaluasi tools',
    'evaluasi tool',
    'perbandingan tools',
    'benchmark tools',
    'uji coba tools',
    'eksplorasi tools',
    'rekomendasi tools',
    'tools server',
    'tools di server',
    'tool server',
    'monitoring tools',
    'prometheus',
    'grafana',
    'zabbix',
    'uptime kuma',
    'portainer',
    'dokploy',
    'coolify',
    'wazuh',
    'ansible',
    'terraform',
    'minio',
    'netdata',
    'kibana',
    'loki',
  ];

  static const List<String> _printerKeywords = [
    'printer',
    'print',
    'tinta',
    'toner',
    'cartridge',
    'paper jam',
    'kertas macet',
    'spooler',
    'scanner',
    'epson',
    'canon',
    'brother',
    'laserjet',
    'head cleaning',
    'reset printer',
    'driver printer',
    'sharing printer',
    'share printer',
  ];

  static const List<String> _networkKeywords = [
    'router',
    'mikrotik',
    'access point',
    'wifi',
    'wi-fi',
    'ssid',
    'jaringan',
    'network',
    'lan',
    'wan',
    'vlan',
    'switch',
    'kabel utp',
    'kabel lan',
    'crimping',
    'rj45',
    'patch cord',
    'dhcp',
    'ip conflict',
    'konflik ip',
    'bandwidth',
    'isp',
    'internet',
    'modem',
    'unifi',
    'tp-link',
    'tplink',
    'ruijie',
    'tenda',
    'fiber optic',
    'ont',
    'tarik kabel',
    'instalasi kabel',
  ];

  static const List<String> _companyDivisionKeywords = [
    'upk',
    'takziah',
    'takziyah',
    'festival',
    'bantu divisi',
    'divisi lain',
    'kegiatan pt',
    'acara pt',
    'panitia',
    'gotong royong',
    'dokumentasi acara',
    'sound system',
    'proyektor',
    'zoom meeting',
    'absensi acara',
    'hut',
    'pengajian',
    'senam',
    'lomba',
    'event kantor',
    'acara kantor',
  ];

  static const List<String> _webAppKeywords = [
    'menganalisis kode',
    'menganalisa kode',
    'kode sistem',
    'source code',
    'coding',
    'ngoding',
    'laravel',
    'flutter',
    'react',
    'vue',
    'nextjs',
    'next.js',
    'nuxt',
    'codeigniter',
    'php',
    'javascript',
    'typescript',
    'dart',
    'blade',
    'controller',
    'migration',
    'seeder',
    'routing',
    'endpoint',
    'rest api',
    'api',
    'frontend',
    'backend',
    'ui/ux',
    'crud',
    'mysql',
    'postgresql',
    'postgres',
    'database',
    'query',
    'bugfix',
    'fix bug',
    'perbaikan bug',
    'fitur',
    'modul',
    'pull request',
    'repository',
    'uat',
    'project web',
    'aplikasi web',
    'sistem informasi',
    'halaman',
    'tampilan',
    'desain ui',
    'wireframe',
    'figma',
  ];

  static const List<String> _serverInfraKeywords = [
    'eskalasi',
    'infrastruktur',
    'server',
    'proxmox',
    'vmware',
    'esxi',
    'vm',
    'virtual machine',
    'vps',
    'ubuntu server',
    'debian',
    'centos',
    'ssh',
    'firewall',
    'ufw',
    'iptables',
    'backup server',
    'restore server',
    'storage server',
    'nas',
    'raid',
    'ups',
    'rak server',
    'rack server',
    'ruang server',
    'data center',
    'datacenter',
    'active directory',
    'ldap',
    'vpn',
    'wireguard',
    'openvpn',
    'cron',
    'crontab',
    'disk penuh',
    'storage penuh',
    'server down',
  ];

  static const List<String> _hardwareKeywords = [
    'ram',
    'ssd',
    'hdd',
    'nvme',
    'harddisk',
    'hardisk',
    'motherboard',
    'mainboard',
    'psu',
    'power supply',
    'vga',
    'gpu',
    'processor',
    'cpu',
    'keyboard',
    'mouse',
    'monitor',
    'lcd',
    'baterai laptop',
    'charger laptop',
    'upgrade pc',
    'upgrade laptop',
    'penambahan hardware',
    'analisis hardware',
    'analisa hardware',
    'rakit pc',
    'bongkar pc',
    'bongkar laptop',
    'thermal paste',
    'kipas',
    'hardware',
    'spesifikasi pc',
    'spesifikasi laptop',
    'komponen pc',
    'komponen laptop',
  ];

  static const List<String> _softwareKeywords = [
    'install',
    'instalasi',
    'uninstall',
    'reinstall',
    'install ulang',
    'format ulang',
    'konfigurasi software',
    'setting software',
    'perbaikan software',
    'aktivasi',
    'lisensi',
    'microsoft office',
    'ms office',
    'office',
    'word',
    'excel',
    'outlook',
    'email client',
    'windows',
    'driver',
    'antivirus',
    'anydesk',
    'teamviewer',
    'chrome',
    'browser',
    'adobe',
    'pdf',
    'update windows',
    'blue screen',
    'bsod',
    'troubleshooting pc',
    'troubleshooting laptop',
    'error aplikasi',
    'software',
  ];
}
