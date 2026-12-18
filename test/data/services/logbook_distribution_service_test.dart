import 'package:flutter_test/flutter_test.dart';
import 'package:maint_deck/data/repositories/logbook_repository.dart';
import 'package:maint_deck/data/services/github_api_service.dart';
import 'package:maint_deck/data/services/local_storage_service.dart';
import 'package:maint_deck/data/services/logbook_distribution_service.dart';
import 'package:maint_deck/data/services/secure_storage_service.dart';
import 'package:maint_deck/domain/models/daily_logbook_entry.dart';
import 'package:maint_deck/domain/models/logbook_bundle.dart';
import 'package:maint_deck/domain/models/logbook_distribution.dart';
import 'package:maint_deck/domain/models/project_entry.dart';

void main() {
  group('LogbookDistributionService', () {
    final service = LogbookDistributionService();

    DailyLogbookEntry makeLog(DateTime date, List<String> activities) {
      return DailyLogbookEntry(
        id: 'log_${date.toIso8601String()}',
        date: date,
        activities: activities,
        learning: '-',
        obstacles: '-',
        createdAt: date,
        updatedAt: date,
      );
    }

    test('screens activities across all 9 categories and isolates Project Web/Aplikasi', () {
      final logs = [
        makeLog(DateTime(2026, 9, 23), [
          'Menganalisis kode sistem cpb pada modul login.',
          'Menganalisa kode sistem cpb pada bagian edit.',
          'Menyusun panduan deployment R&D, QMS, dan HRIS dengan Docker Compose dan Nginx.',
        ]),
        makeLog(DateTime(2026, 9, 24), [
          'Riset dan evaluasi tools monitoring Grafana dan Prometheus untuk server.',
          'Memperbaiki printer Epson L3210 yang mengalami kertas macet.',
          'Setting ulang 4 router Wi-Fi menjadi mode Access Point.',
        ]),
        makeLog(DateTime(2026, 9, 25), [
          'Install Microsoft Office dan konfigurasi email Outlook di PC admin.',
          'Eskalasi incident storage penuh pada VM Proxmox di ruang server.',
          'Membantu panitia kegiatan UPK dan festival PT.',
          'Upgrade RAM 8GB dan tambah SSD NVMe pada laptop staff.',
          'Mengerjakan fitur dashboard pada sistem SIMRS.',
        ]),
      ];

      final summary = service.buildDistribution(dailyLogs: logs);

      expect(summary.totalLogbookDates, equals(3));
      expect(summary.totalActivities, equals(11));
      expect(summary.activeCategoryCount, equals(9));
      expect(summary.uncategorizedItems, isEmpty);

      // Non-web categories each contain ONLY their matching activities (no web coding leaked).
      expect(
        summary
            .bucketFor(LogbookDistributionCategory.serverDeployment)
            .totalActivities,
        equals(1),
      );
      expect(
        summary
            .bucketFor(LogbookDistributionCategory.serverToolsAnalysis)
            .totalActivities,
        equals(1),
      );
      expect(
        summary
            .bucketFor(LogbookDistributionCategory.printerSupport)
            .totalActivities,
        equals(1),
      );
      expect(
        summary
            .bucketFor(LogbookDistributionCategory.networkSupport)
            .totalActivities,
        equals(1),
      );
      expect(
        summary
            .bucketFor(LogbookDistributionCategory.softwareSupport)
            .totalActivities,
        equals(1),
      );
      expect(
        summary
            .bucketFor(LogbookDistributionCategory.serverEscalationInfra)
            .totalActivities,
        equals(1),
      );
      expect(
        summary
            .bucketFor(LogbookDistributionCategory.companyDivisionSupport)
            .totalActivities,
        equals(1),
      );
      expect(
        summary
            .bucketFor(LogbookDistributionCategory.hardwarePcLaptop)
            .totalActivities,
        equals(1),
      );

      // Project Web/Aplikasi groups by system name with per-system date & total counts.
      final webBucket = summary.bucketFor(
        LogbookDistributionCategory.projectWebApp,
      );
      expect(webBucket.totalActivities, equals(3));

      final cpbSystem = summary.webSystemBuckets.firstWhere(
        (b) => b.systemName == 'CPB',
      );
      expect(cpbSystem.totalActivities, equals(2));
      expect(cpbSystem.uniqueDatesCount, equals(1));

      final simrsSystem = summary.webSystemBuckets.firstWhere(
        (b) => b.systemName == 'SIMRS',
      );
      expect(simrsSystem.totalActivities, equals(1));
      expect(simrsSystem.isAutoDetected, isTrue);
    });

    test('respects manual overrides for categories and Web/App systems', () {
      final date = DateTime(2026, 10, 1);
      const activity = 'Koordinasi singkat dengan mentor terkait tugas pekan ini.';
      final logs = [makeLog(date, [activity])];

      final initial = service.buildDistribution(dailyLogs: logs);
      expect(initial.uncategorizedItems, hasLength(1));

      final key = LogbookDistributionService.buildItemKey(date, activity);
      final overridden = service.buildDistribution(
        dailyLogs: logs,
        manualOverrides: {
          key: LogbookDistributionService.encodeWebSystemOverride('HRIS'),
        },
      );

      expect(overridden.uncategorizedItems, isEmpty);
      final hris = overridden.webSystemBuckets.firstWhere(
        (b) => b.systemName == 'HRIS',
      );
      expect(hris.totalActivities, equals(1));
      expect(hris.items.first.isManualOverride, isTrue);
    });
  });

  group('LogbookRepository legacy project backup', () {
    test('automatically archives existing saved projects on load without deleting them', () async {
      final now = DateTime(2026, 11, 20);
      final legacyProject = ProjectEntry(
        id: 'legacy-proj-1',
        title: 'Project Lama Tersimpan',
        clientOrSite: 'Kantor Pusat',
        category: 'Infrastruktur',
        status: ProjectStatus.completed,
        startDate: now,
        createdAt: now,
        updatedAt: now,
      );

      final store = InMemoryLogbookLocalStore();
      await store.save(LogbookBundle(projects: [legacyProject]));

      final repo = LogbookRepository(
        localStore: store,
        secretStore: InMemorySecretStore(),
        githubApiService: GithubApiService(),
      );
      final loaded = await repo.load();

      // Active projects cleared (hidden from UI), archived backup safely preserved.
      expect(loaded.projects, isEmpty);
      expect(loaded.archivedProjects, hasLength(1));
      expect(loaded.archivedProjects.first.id, equals('legacy-proj-1'));
      expect(
        loaded.archivedProjects.first.title,
        equals('Project Lama Tersimpan'),
      );

      // Verify persisted backup survives subsequent reloads.
      final reloaded = await store.load();
      expect(reloaded.projects, isEmpty);
      expect(reloaded.archivedProjects, hasLength(1));
    });
  });
}
