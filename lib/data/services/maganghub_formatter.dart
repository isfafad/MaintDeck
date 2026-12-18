import 'package:intl/intl.dart';

import '../../domain/models/daily_logbook_entry.dart';
import '../../domain/models/sync_status.dart';

/// Formats and parses daily logbook entries for the Maganghub `.txt` and `.md` formats.
class MaganghubLogbookFormatter {
  static final DateFormat _shortDateFmt = DateFormat('dd/MM/yy');
  static final RegExp _dateLineRegex = RegExp(
    r'^(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})(?:\s+(.*))?$',
  );
  static final RegExp _bulletPrefixRegex = RegExp(r'^[-•*]\s+');

  String formatDate(DateTime date) => _shortDateFmt.format(date);

  /// Stable date key `YYYY-MM-DD` for deduplicating/matching entries by calendar day.
  String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses a date token like `24/09/26`, `3/12/2026`, or `24-09-26`.
  DateTime? parseDateToken(String token) {
    final parts = token.trim().split(RegExp(r'[/-]'));
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    var year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    if (year < 100) {
      year += 2000;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  /// Formats a single [DailyLogbookEntry] in the exact Maganghub `.txt` layout.
  String formatEntryTxt(DailyLogbookEntry entry) {
    final buf = StringBuffer()
      ..writeln(_shortDateFmt.format(entry.date))
      ..writeln('Uraian Aktivitas');

    final activities = entry.activities
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
    if (activities.isEmpty) {
      buf.writeln('- -');
    } else {
      for (final item in activities) {
        final cleaned = item.startsWith('- ') ? item.substring(2).trim() : item;
        buf.writeln('- $cleaned');
      }
    }

    buf
      ..writeln()
      ..writeln('Pembelajaran yang Diperoleh')
      ..writeln(
        entry.learning.trim().isEmpty ? '-' : entry.learning.trim(),
      )
      ..writeln()
      ..writeln('Kendala yang Dialami')
      ..write(
        entry.obstacles.trim().isEmpty ? '-' : entry.obstacles.trim(),
      );

    return buf.toString();
  }

  /// Formats a single [DailyLogbookEntry] in readable Markdown layout.
  String formatEntryMarkdown(DailyLogbookEntry entry) {
    final buf = StringBuffer()
      ..writeln('## ${_shortDateFmt.format(entry.date)}')
      ..writeln()
      ..writeln('### Uraian Aktivitas');

    final activities = entry.activities
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
    if (activities.isEmpty) {
      buf.writeln('- -');
    } else {
      for (final item in activities) {
        final cleaned = item.startsWith('- ') ? item.substring(2).trim() : item;
        buf.writeln('- $cleaned');
      }
    }

    buf
      ..writeln()
      ..writeln('### Pembelajaran yang Diperoleh')
      ..writeln(
        entry.learning.trim().isEmpty ? '-' : entry.learning.trim(),
      )
      ..writeln()
      ..writeln('### Kendala yang Dialami')
      ..write(
        entry.obstacles.trim().isEmpty ? '-' : entry.obstacles.trim(),
      );

    return buf.toString();
  }

  /// Appends new [entries] chronologically to [existingContent] without erasing history,
  /// and updates matching date blocks in-place to avoid duplicate dates.
  String appendEntriesToTxt({
    required String existingContent,
    required List<DailyLogbookEntry> entries,
  }) {
    if (entries.isEmpty) return existingContent;
    final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));

    final normalizedExisting = existingContent
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trimRight();
    if (normalizedExisting.isEmpty) {
      final newBlocks = sorted.map(formatEntryTxt).join('\n\n');
      return '$newBlocks\n';
    }

    // Split existing content into raw blocks keyed by parsed date so untouched
    // historical sections stay byte-for-byte identical.
    final lines = normalizedExisting.split('\n');
    final preamble = <String>[];
    final blocks = <({String? key, List<String> lines})>[];
    ({String? key, List<String> lines})? current;

    for (final line in lines) {
      final match = _dateLineRegex.firstMatch(line.trim());
      final parsedDate = match != null ? parseDateToken(match.group(1)!) : null;
      if (parsedDate != null) {
        if (current != null) {
          blocks.add(current);
        }
        current = (key: dateKey(parsedDate), lines: [line]);
      } else if (current != null) {
        current.lines.add(line);
      } else {
        preamble.add(line);
      }
    }
    if (current != null) {
      blocks.add(current);
    }

    final toAppend = <DailyLogbookEntry>[];
    for (final entry in sorted) {
      final key = dateKey(entry.date);
      final existingIdx = blocks.lastIndexWhere((b) => b.key == key);
      if (existingIdx >= 0) {
        blocks[existingIdx] = (
          key: key,
          lines: formatEntryTxt(entry).split('\n'),
        );
      } else {
        toAppend.add(entry);
      }
    }

    final segments = <String>[];
    final preambleText = preamble.join('\n').trim();
    if (preambleText.isNotEmpty) {
      segments.add(preambleText);
    }
    for (final block in blocks) {
      final blockText = block.lines.join('\n').trim();
      if (blockText.isNotEmpty) {
        segments.add(blockText);
      }
    }
    for (final entry in toAppend) {
      segments.add(formatEntryTxt(entry));
    }

    return '${segments.join('\n\n')}\n';
  }

  /// Parses the entire `Maganghub-logbook.txt` content into structured [DailyLogbookEntry] items.
  ///
  /// Handles spelling/case variants (`Uraian Aktivitas`/`Uraian Aktifitas`),
  /// optional date line suffixes (e.g. `[TIDAK COMMIT SESUAI HARI]`),
  /// `DD/MM/YY` or `DD/MM/YYYY` dates, and optional/missing sections.
  List<DailyLogbookEntry> parseTxtToEntries(String txtContent) {
    final normalized = txtContent
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim();
    if (normalized.isEmpty) return const [];

    final lines = normalized.split('\n');
    final entries = <DailyLogbookEntry>[];
    final dateCounts = <String, int>{};

    DateTime? currentDate;
    String? currentDateNote;
    var currentSection = '';
    final activities = <String>[];
    final learningLines = <String>[];
    final obstacleLines = <String>[];

    String joinParagraphLines(List<String> rawLines) {
      var start = 0;
      var end = rawLines.length;
      while (start < end && rawLines[start].trim().isEmpty) {
        start++;
      }
      while (end > start && rawLines[end - 1].trim().isEmpty) {
        end--;
      }
      if (start >= end) return '';
      final out = <String>[];
      var lastBlank = false;
      for (var i = start; i < end; i++) {
        final t = rawLines[i].trim();
        if (t.isEmpty) {
          if (!lastBlank) {
            out.add('');
            lastBlank = true;
          }
        } else {
          out.add(t);
          lastBlank = false;
        }
      }
      return out.join('\n').trim();
    }

    void flushCurrent() {
      final d = currentDate;
      if (d == null) return;
      final key = dateKey(d);
      final count = (dateCounts[key] ?? 0) + 1;
      dateCounts[key] = count;
      final id = count == 1 ? 'txt_$key' : 'txt_${key}_$count';

      final cleanedActivities = activities
          .map((a) => a.trim())
          .where((a) => a.isNotEmpty)
          .toList();
      final filteredActivities =
          cleanedActivities.length == 1 && cleanedActivities.first == '-'
          ? <String>[]
          : cleanedActivities;

      final note = currentDateNote?.trim();
      entries.add(
        DailyLogbookEntry(
          id: id,
          date: d,
          activities: filteredActivities,
          learning: joinParagraphLines(learningLines),
          obstacles: joinParagraphLines(obstacleLines),
          dateNote: (note != null && note.isNotEmpty) ? note : null,
          createdAt: d,
          updatedAt: d,
          syncStatus: SyncStatus.synced,
        ),
      );

      currentDate = null;
      currentDateNote = null;
      currentSection = '';
      activities.clear();
      learningLines.clear();
      obstacleLines.clear();
    }

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();

      if (trimmed.isEmpty) {
        if (currentDate != null) {
          if (currentSection == 'learning') {
            learningLines.add('');
          } else if (currentSection == 'obstacles') {
            obstacleLines.add('');
          }
        }
        continue;
      }

      final dateMatch = _dateLineRegex.firstMatch(trimmed);
      if (dateMatch != null) {
        final parsed = parseDateToken(dateMatch.group(1)!);
        if (parsed != null) {
          flushCurrent();
          currentDate = parsed;
          currentDateNote = dateMatch.group(2)?.trim();
          continue;
        }
      }

      if (currentDate == null) {
        continue;
      }

      final lowerNoColon = trimmed
          .toLowerCase()
          .replaceAll(RegExp(r':+$'), '')
          .trim();

      if (lowerNoColon == 'uraian aktivitas' ||
          lowerNoColon == 'uraian aktifitas') {
        currentSection = 'activities';
        continue;
      }
      if (lowerNoColon == 'pembelajaran yang diperoleh') {
        currentSection = 'learning';
        continue;
      }
      if (lowerNoColon == 'kendala yang dialami') {
        currentSection = 'obstacles';
        continue;
      }

      // Handle inline "Section: value" format if present.
      final lower = trimmed.toLowerCase();
      if (lower.startsWith('uraian aktivitas:') ||
          lower.startsWith('uraian aktifitas:')) {
        currentSection = 'activities';
        final inline = trimmed.substring(trimmed.indexOf(':') + 1).trim();
        if (inline.isNotEmpty) {
          activities.add(inline.replaceFirst(_bulletPrefixRegex, '').trim());
        }
        continue;
      }
      if (lower.startsWith('pembelajaran yang diperoleh:')) {
        currentSection = 'learning';
        final inline = trimmed.substring(trimmed.indexOf(':') + 1).trim();
        if (inline.isNotEmpty) {
          learningLines.add(inline);
        }
        continue;
      }
      if (lower.startsWith('kendala yang dialami:')) {
        currentSection = 'obstacles';
        final inline = trimmed.substring(trimmed.indexOf(':') + 1).trim();
        if (inline.isNotEmpty) {
          obstacleLines.add(inline);
        }
        continue;
      }

      switch (currentSection) {
        case 'learning':
          learningLines.add(trimmed);
        case 'obstacles':
          obstacleLines.add(trimmed);
        default:
          final item = trimmed.replaceFirst(_bulletPrefixRegex, '').trim();
          if (item.isNotEmpty) {
            activities.add(item);
          }
      }
    }

    flushCurrent();
    return entries;
  }

  /// Appends [entries] chronologically to existing Markdown logbook content.
  String appendEntriesToMarkdown({
    required String existingContent,
    required List<DailyLogbookEntry> entries,
  }) {
    if (entries.isEmpty) return existingContent;
    final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));
    final newBlocks = sorted.map(formatEntryMarkdown).join('\n\n---\n\n');

    final trimmedExisting = existingContent.trimRight();
    if (trimmedExisting.isEmpty) {
      return '# Maganghub Logbook\n\n$newBlocks\n';
    }
    return '$trimmedExisting\n\n---\n\n$newBlocks\n';
  }

  /// Converts the entire `Maganghub-logbook.txt` content into structured Markdown.
  ///
  /// Preserves every historical and newly appended entry so `.md` mirrors `.txt` 1:1.
  String convertTxtToMarkdown(String txtContent) {
    final normalized = txtContent.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) {
      return '# Maganghub Logbook\n\n_Belum ada catatan logbook._\n';
    }

    final lines = normalized.split('\n');
    final buf = StringBuffer()..writeln('# Maganghub Logbook');
    var hasAnyDateSection = false;
    var lastWasBlank = false;

    void writeBlankOnce() {
      if (!lastWasBlank) {
        buf.writeln();
        lastWasBlank = true;
      }
    }

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        writeBlankOnce();
        continue;
      }

      final dateMatch = _dateLineRegex.firstMatch(trimmed);
      if (dateMatch != null) {
        final dateOnly = dateMatch.group(1)!;
        if (hasAnyDateSection) {
          writeBlankOnce();
          buf.writeln('---');
          buf.writeln();
        } else {
          writeBlankOnce();
        }
        buf.writeln('## $dateOnly');
        buf.writeln();
        hasAnyDateSection = true;
        lastWasBlank = true;
        continue;
      }

      final lower = trimmed.toLowerCase().replaceAll(RegExp(r':+$'), '').trim();
      if (lower == 'uraian aktivitas' ||
          lower == 'uraian aktifitas' ||
          lower == 'pembelajaran yang diperoleh' ||
          lower == 'kendala yang dialami') {
        if (lower != 'uraian aktivitas' && lower != 'uraian aktifitas') {
          writeBlankOnce();
        }
        buf.writeln('### $trimmed');
        lastWasBlank = false;
        continue;
      }

      buf.writeln(trimmed);
      lastWasBlank = false;
    }

    return '${buf.toString().trimRight()}\n';
  }
}
