import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maint_deck/data/repositories/logbook_repository.dart';
import 'package:maint_deck/data/services/github_api_service.dart';
import 'package:maint_deck/data/services/local_storage_service.dart';
import 'package:maint_deck/data/services/secure_storage_service.dart';
import 'package:maint_deck/domain/models/daily_logbook_entry.dart';
import 'package:maint_deck/domain/models/github_settings.dart';
import 'package:maint_deck/domain/models/network_entry.dart';
import 'package:maint_deck/domain/models/sync_status.dart';

void main() {
  group('LogbookRepository Maganghub GitHub Append-Push', () {
    test('reads existing Maganghub-logbook.txt, appends new entry, and excludes WiFi secrets', () async {
      const priorTxt = '''25/11/26
Uraian Aktivitas
- Menyusun panduan deployment R&D, QMS, dan HRIS.

Pembelajaran yang Diperoleh
Pemetaan spesifikasi container multi-aplikasi.

Kendala yang Dialami
Perbedaan konfigurasi server block Nginx.
''';

      List<Map<String, dynamic>>? pushedTree;
      String? pushedCommitMessage;

      final mockClient = MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET' && path == '/repos/alice/maganghub') {
          return http.Response(
            jsonEncode({
              'full_name': 'alice/maganghub',
              'private': false,
              'default_branch': 'main',
            }),
            200,
          );
        }
        if (request.method == 'GET' &&
            path == '/repos/alice/maganghub/contents/Maganghub-logbook.txt') {
          return http.Response(
            jsonEncode({
              'content': base64Encode(utf8.encode(priorTxt)),
              'encoding': 'base64',
            }),
            200,
          );
        }
        if (request.method == 'GET' &&
            path == '/repos/alice/maganghub/contents/Maganghub-logbook.md') {
          return http.Response('Not Found', 404);
        }
        if (request.method == 'GET' &&
            path == '/repos/alice/maganghub/git/ref/heads/main') {
          return http.Response(
            jsonEncode({
              'object': {'sha': 'head-sha-1'},
            }),
            200,
          );
        }
        if (request.method == 'GET' &&
            path == '/repos/alice/maganghub/git/commits/head-sha-1') {
          return http.Response(
            jsonEncode({
              'tree': {'sha': 'base-tree-sha-1'},
            }),
            200,
          );
        }
        if (request.method == 'POST' &&
            path == '/repos/alice/maganghub/git/trees') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          pushedTree = (body['tree'] as List<dynamic>)
              .cast<Map<String, dynamic>>();
          return http.Response(jsonEncode({'sha': 'new-tree-sha-2'}), 201);
        }
        if (request.method == 'POST' &&
            path == '/repos/alice/maganghub/git/commits') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          pushedCommitMessage = body['message'] as String;
          return http.Response(jsonEncode({'sha': 'new-commit-sha-3'}), 201);
        }
        if (request.method == 'PATCH' &&
            path == '/repos/alice/maganghub/git/refs/heads/main') {
          return http.Response(jsonEncode({'ref': 'refs/heads/main'}), 200);
        }
        return http.Response('Unexpected ${request.method} $path', 500);
      });

      final repo = LogbookRepository(
        localStore: InMemoryLogbookLocalStore(),
        secretStore: InMemorySecretStore(),
        githubApiService: GithubApiService(client: mockClient),
      );
      await repo.load();
      await repo.saveGithubConfig(
        settings: const GithubSettings(
          owner: 'alice',
          repo: 'maganghub',
          branch: 'main',
          txtFilePath: 'Maganghub-logbook.txt',
          alsoGenerateMarkdown: true,
          mdFilePath: 'Maganghub-logbook.md',
        ),
        token: 'ghp_test_token',
      );

      final now = DateTime(2026, 11, 30, 16, 0);
      // Local-only Wi-Fi password must never be pushed to Maganghub-logbook.txt.
      await repo.upsertNetwork(
        NetworkEntry(
          id: 'n1',
          siteName: 'AP Ruang Kerja',
          ssid: 'KANTOR-AP-01',
          password: 'RahasiaWifiJanganPush',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.upsertDailyLog(
        DailyLogbookEntry(
          id: 'd1',
          date: now,
          activities: const ['Konfigurasi 4 Wi-Fi menjadi Access Point.'],
          learning: 'Memahami mode Access Point dan penonaktifan DHCP.',
          obstacles: 'Konflik IP awal pada salah satu router.',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final result = await repo.pushLogbookToGithub();

      expect(result.commitSha, equals('new-commit-sha-3'));
      expect(result.filesCount, equals(2)); // .txt and .md
      expect(pushedCommitMessage, equals('logbook: tambah catatan 30/11/26'));
      expect(pushedTree, isNotNull);

      final txtItem = pushedTree!.firstWhere(
        (e) => e['path'] == 'Maganghub-logbook.txt',
      );
      final txtContent = txtItem['content'] as String;
      expect(txtContent, contains('25/11/26'));
      expect(txtContent, contains('30/11/26'));
      expect(txtContent, contains('Konfigurasi 4 Wi-Fi menjadi Access Point.'));
      expect(txtContent, isNot(contains('RahasiaWifiJanganPush')));

      final mdItem = pushedTree!.firstWhere(
        (e) => e['path'] == 'Maganghub-logbook.md',
      );
      final mdContent = mdItem['content'] as String;
      // Both historical (25/11/26) and new (30/11/26) entries from .txt appear in .md.
      expect(mdContent, contains('## 25/11/26'));
      expect(mdContent, contains('## 30/11/26'));
      expect(mdContent, contains('Menyusun panduan deployment R&D, QMS, dan HRIS.'));
      expect(repo.bundle.dailyLogs.first.syncStatus, SyncStatus.synced);
    });

    test('syncMarkdownFromRemoteTxt regenerates .md directly from GitHub .txt', () async {
      const remoteTxt = '''24/11/26
Uraian Aktivitas
- Aktivitas lama di GitHub.

Pembelajaran yang Diperoleh
Pelajaran lama.

Kendala yang Dialami
Kendala lama.
''';
      List<Map<String, dynamic>>? pushedTree;

      final mockClient = MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET' && path == '/repos/alice/maganghub') {
          return http.Response(
            jsonEncode({
              'full_name': 'alice/maganghub',
              'private': false,
              'default_branch': 'main',
            }),
            200,
          );
        }
        if (request.method == 'GET' &&
            path == '/repos/alice/maganghub/contents/Maganghub-logbook.txt') {
          return http.Response(
            jsonEncode({
              'content': base64Encode(utf8.encode(remoteTxt)),
              'encoding': 'base64',
            }),
            200,
          );
        }
        if (request.method == 'GET' &&
            path == '/repos/alice/maganghub/git/ref/heads/main') {
          return http.Response(
            jsonEncode({
              'object': {'sha': 'head-sha-1'},
            }),
            200,
          );
        }
        if (request.method == 'GET' &&
            path == '/repos/alice/maganghub/git/commits/head-sha-1') {
          return http.Response(
            jsonEncode({
              'tree': {'sha': 'base-tree-sha-1'},
            }),
            200,
          );
        }
        if (request.method == 'POST' &&
            path == '/repos/alice/maganghub/git/trees') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          pushedTree = (body['tree'] as List<dynamic>)
              .cast<Map<String, dynamic>>();
          return http.Response(jsonEncode({'sha': 'new-tree-sha-2'}), 201);
        }
        if (request.method == 'POST' &&
            path == '/repos/alice/maganghub/git/commits') {
          return http.Response(jsonEncode({'sha': 'new-commit-sha-4'}), 201);
        }
        if (request.method == 'PATCH' &&
            path == '/repos/alice/maganghub/git/refs/heads/main') {
          return http.Response(jsonEncode({'ref': 'refs/heads/main'}), 200);
        }
        return http.Response('Unexpected ${request.method} $path', 500);
      });

      final repo = LogbookRepository(
        localStore: InMemoryLogbookLocalStore(),
        secretStore: InMemorySecretStore(),
        githubApiService: GithubApiService(client: mockClient),
      );
      await repo.load();
      await repo.saveGithubConfig(
        settings: const GithubSettings(
          owner: 'alice',
          repo: 'maganghub',
          branch: 'main',
          txtFilePath: 'Maganghub-logbook.txt',
          mdFilePath: 'Maganghub-logbook.md',
        ),
        token: 'ghp_test_token',
      );

      final synced = await repo.syncMarkdownFromRemoteTxt();

      expect(synced.result.commitSha, equals('new-commit-sha-4'));
      expect(synced.mdContent, contains('## 24/11/26'));
      expect(synced.mdContent, contains('Aktivitas lama di GitHub.'));
      expect(pushedTree!.length, equals(1));
      expect(pushedTree!.first['path'], equals('Maganghub-logbook.md'));
    });

    test('pullDailyLogsFromRemoteTxt loads all dates from GitHub .txt and preserves local pending drafts', () async {
      const remoteTxt = '''23/09/26
Uraian Aktifitas
- Analisis awal sistem.

Pembelajaran yang diperoleh
Struktur codebase.

Kendala yang dialami
-

24/09/26
Uraian Aktivitas
- Implementasi perbaikan bug.

Pembelajaran yang Diperoleh
Debugging cepat.

Kendala yang Dialami
Tidak ada.
''';

      final mockClient = MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET' && path == '/repos/alice/maganghub') {
          return http.Response(
            jsonEncode({
              'full_name': 'alice/maganghub',
              'private': false,
              'default_branch': 'main',
            }),
            200,
          );
        }
        if (request.method == 'GET' &&
            path == '/repos/alice/maganghub/contents/Maganghub-logbook.txt') {
          return http.Response(
            jsonEncode({
              'content': base64Encode(utf8.encode(remoteTxt)),
              'encoding': 'base64',
            }),
            200,
          );
        }
        return http.Response('Unexpected ${request.method} $path', 500);
      });

      final repo = LogbookRepository(
        localStore: InMemoryLogbookLocalStore(),
        secretStore: InMemorySecretStore(),
        githubApiService: GithubApiService(client: mockClient),
      );
      await repo.load();
      await repo.saveGithubConfig(
        settings: const GithubSettings(
          owner: 'alice',
          repo: 'maganghub',
          branch: 'main',
          txtFilePath: 'Maganghub-logbook.txt',
        ),
        token: 'ghp_test_token',
      );

      // Local pending draft on a newer date must be preserved after pull.
      final draftDate = DateTime(2026, 12, 16);
      await repo.upsertDailyLog(
        DailyLogbookEntry(
          id: 'local-draft-1',
          date: draftDate,
          activities: const ['Draf aktivitas lokal hari ini.'],
          learning: 'Belajar hari ini.',
          obstacles: '-',
          createdAt: draftDate,
          updatedAt: draftDate,
        ),
      );

      final res = await repo.pullDailyLogsFromRemoteTxt();

      expect(res.syncedFromTxt, equals(2));
      expect(res.localPending, equals(1));
      expect(res.totalEntries, equals(3));
      expect(repo.bundle.dailyLogs, hasLength(3));
      expect(repo.bundle.dailyLogs[0].date, equals(draftDate));
      expect(repo.bundle.dailyLogs[0].syncStatus, equals(SyncStatus.pending));
      expect(repo.bundle.dailyLogs[1].date, equals(DateTime(2026, 9, 24)));
      expect(repo.bundle.dailyLogs[1].syncStatus, equals(SyncStatus.synced));
      expect(repo.bundle.dailyLogs[2].date, equals(DateTime(2026, 9, 23)));
      expect(repo.bundle.dailyLogs[2].syncStatus, equals(SyncStatus.synced));
    });
  });
}
