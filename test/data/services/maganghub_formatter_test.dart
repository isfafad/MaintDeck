import 'package:flutter_test/flutter_test.dart';
import 'package:maint_deck/data/services/maganghub_formatter.dart';
import 'package:maint_deck/domain/models/daily_logbook_entry.dart';

void main() {
  group('MaganghubLogbookFormatter', () {
    final formatter = MaganghubLogbookFormatter();
    final now = DateTime(2026, 11, 26, 17, 0);

    final entry = DailyLogbookEntry(
      id: 'd1',
      date: DateTime(2026, 11, 26),
      activities: const [
        'Setting ulang 4 perangkat Wi-Fi menjadi mode Access Point.',
        'Memperbarui SSID dan password masing-masing ruang.',
      ],
      learning:
          'Memahami konfigurasi mode Access Point dan penonaktifan DHCP agar jaringan stabil.',
      obstacles:
          'Salah satu router lama sempat mengalami konflik IP default saat dihubungkan ke switch.',
      createdAt: now,
      updatedAt: now,
    );

    test('formats single entry in exact Maganghub .txt layout', () {
      final out = formatter.formatEntryTxt(entry);

      expect(
        out,
        equals('''26/11/26
Uraian Aktivitas
- Setting ulang 4 perangkat Wi-Fi menjadi mode Access Point.
- Memperbarui SSID dan password masing-masing ruang.

Pembelajaran yang Diperoleh
Memahami konfigurasi mode Access Point dan penonaktifan DHCP agar jaringan stabil.

Kendala yang Dialami
Salah satu router lama sempat mengalami konflik IP default saat dihubungkan ke switch.'''),
      );
    });

    test('appends new entry chronologically onto existing .txt without overwriting history', () {
      const existingTxt = '''24/11/26
Uraian Aktivitas
- Membimbing rekan tim CI/CD pipeline.

Pembelajaran yang Diperoleh
Pengalaman pendampingan teknis.

Kendala yang Dialami
Kesesuaian izin akses direktori runner.
''';

      final updated = formatter.appendEntriesToTxt(
        existingContent: existingTxt,
        entries: [entry],
      );

      expect(updated, startsWith('24/11/26\nUraian Aktivitas'));
      expect(updated, contains('26/11/26\nUraian Aktivitas'));
      expect(updated.indexOf('24/11/26'), lessThan(updated.indexOf('26/11/26')));
    });

    test('formats and appends Markdown .md output', () {
      final updatedMd = formatter.appendEntriesToMarkdown(
        existingContent: '',
        entries: [entry],
      );

      expect(updatedMd, startsWith('# Maganghub Logbook'));
      expect(updatedMd, contains('## 26/11/26'));
      expect(updatedMd, contains('### Uraian Aktivitas'));
      expect(updatedMd, contains('### Pembelajaran yang Diperoleh'));
      expect(updatedMd, contains('### Kendala yang Dialami'));
    });

    test('converts entire multi-day Maganghub .txt into structured .md', () {
      const fullTxt = '''24/11/26
Uraian Aktivitas
- Membimbing rekan tim CI/CD pipeline.

Pembelajaran yang Diperoleh
Pengalaman pendampingan teknis.

Kendala yang Dialami
Izin akses direktori runner.

25/11/26
Uraian Aktivitas
- Menyusun panduan deployment Docker Compose.

Pembelajaran yang Diperoleh
Pemetaan spesifikasi container.

Kendala yang Dialami
Perbedaan server block Nginx.
''';

      final md = formatter.convertTxtToMarkdown(fullTxt);

      expect(md, startsWith('# Maganghub Logbook'));
      expect(md, contains('## 24/11/26'));
      expect(md, contains('## 25/11/26'));
      expect(md, contains('---'));
      expect(md, contains('### Uraian Aktivitas'));
      expect(md, contains('- Membimbing rekan tim CI/CD pipeline.'));
      expect(md, contains('### Pembelajaran yang Diperoleh'));
      expect(md, contains('### Kendala yang Dialami'));
      expect(md, contains('Perbedaan server block Nginx.'));
    });

    test('handles Uraian Aktifitas spelling and strips date suffixes in .md', () {
      const txtWithVariants = '''23/09/26
Uraian Aktifitas
- Menganalisis kode sistem cpb.

Pembelajaran yang diperoleh
Pemahaman teknis bertambah.

Kendala yang dialami
Passing data Laravel.

24/09/26 [TIDAK COMMIT SESUAI HARI]
Uraian Aktivitas
- Menganalisa kode sistem cpb pada bagian edit.
''';

      final md = formatter.convertTxtToMarkdown(txtWithVariants);

      expect(md, contains('## 23/09/26'));
      expect(md, contains('### Uraian Aktifitas'));
      expect(md, contains('### Pembelajaran yang diperoleh'));
      expect(md, contains('### Kendala yang dialami'));
      expect(md, contains('## 24/09/26'));
      expect(md, isNot(contains('[TIDAK COMMIT SESUAI HARI]')));
    });

    test('parses multi-date Maganghub .txt into structured DailyLogbookEntry list', () {
      const multiDateTxt = '''23/09/26
Uraian Aktifitas
- Menganalisis kode sistem cpb.
- Memetakan alur routing controller.

Pembelajaran yang diperoleh
Pemahaman teknis bertambah.
Struktur MVC lebih mudah dibaca.

Kendala yang dialami
Passing data Laravel.

24/09/26 [TIDAK COMMIT SESUAI HARI]
Uraian Aktivitas
- Menganalisa kode sistem cpb pada bagian edit.
''';

      final parsed = formatter.parseTxtToEntries(multiDateTxt);

      expect(parsed, hasLength(2));
      expect(parsed[0].date, equals(DateTime(2026, 9, 23)));
      expect(parsed[0].activities, equals([
        'Menganalisis kode sistem cpb.',
        'Memetakan alur routing controller.',
      ]));
      expect(
        parsed[0].learning,
        equals('Pemahaman teknis bertambah.\nStruktur MVC lebih mudah dibaca.'),
      );
      expect(parsed[0].obstacles, equals('Passing data Laravel.'));
      expect(parsed[0].dateNote, isNull);

      expect(parsed[1].date, equals(DateTime(2026, 9, 24)));
      expect(parsed[1].dateNote, equals('[TIDAK COMMIT SESUAI HARI]'));
      expect(
        parsed[1].activities,
        equals(['Menganalisa kode sistem cpb pada bagian edit.']),
      );
      expect(parsed[1].learning, isEmpty);
      expect(parsed[1].obstacles, isEmpty);
    });

    test('updates existing date block in-place instead of duplicating date in .txt', () {
      const existingTxt = '''24/11/26
Uraian Aktivitas
- Aktivitas awal.

Pembelajaran yang Diperoleh
Belajar awal.

Kendala yang Dialami
Kendala awal.

25/11/26
Uraian Aktivitas
- Aktivitas hari kedua.

Pembelajaran yang Diperoleh
Belajar hari kedua.

Kendala yang Dialami
-
''';

      final edited = DailyLogbookEntry(
        id: 'txt_2026-11-24',
        date: DateTime(2026, 11, 24),
        activities: const ['Aktivitas 24/11 diperbarui.'],
        learning: 'Belajar diperbarui.',
        obstacles: 'Tidak ada.',
        createdAt: now,
        updatedAt: now,
      );

      final updated = formatter.appendEntriesToTxt(
        existingContent: existingTxt,
        entries: [edited],
      );

      expect(RegExp(r'24/11/26').allMatches(updated).length, equals(1));
      expect(updated, contains('Aktivitas 24/11 diperbarui.'));
      expect(updated, contains('25/11/26'));
      expect(updated, contains('Aktivitas hari kedua.'));
    });
  });
}
