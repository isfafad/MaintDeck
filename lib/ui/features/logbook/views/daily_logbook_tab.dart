import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/daily_logbook_entry.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../github_sync/views/github_settings_view.dart';
import '../../maintenance/views/maintenance_tab.dart';
import '../view_models/logbook_view_model.dart';
import 'daily_logbook_form_sheet.dart';

/// Combined Logbook tab switching between Maganghub Daily Logbook and Maintenance History.
class LogbookSectionTab extends StatefulWidget {
  const LogbookSectionTab({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<LogbookSectionTab> createState() => _LogbookSectionTabState();
}

class _LogbookSectionTabState extends State<LogbookSectionTab> {
  int _segment = 0; // 0 = Harian (Maganghub), 1 = Perawatan

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withAlpha(130),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegmentPillButton(
                    icon: Icons.menu_book_rounded,
                    label: 'Logbook Harian',
                    selected: _segment == 0,
                    onTap: () => setState(() => _segment = 0),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SegmentPillButton(
                    icon: Icons.build_circle_outlined,
                    label: 'Riwayat Perawatan',
                    selected: _segment == 1,
                    onTap: () => setState(() => _segment = 1),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _segment == 0
              ? _DailyLogbookList(viewModel: widget.viewModel)
              : MaintenanceTab(viewModel: widget.viewModel),
        ),
      ],
    );
  }
}

class _SegmentPillButton extends StatelessWidget {
  const _SegmentPillButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: selected ? Theme.of(context).cardTheme.color : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyLogbookList extends StatefulWidget {
  const _DailyLogbookList({required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<_DailyLogbookList> createState() => _DailyLogbookListState();
}

class _DailyLogbookListState extends State<_DailyLogbookList> {
  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  static final DateFormat _shortDateFmt = DateFormat('dd/MM/yy');

  bool _newestFirst = true;
  bool _showSearch = false;
  String? _selectedMonthKey;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  String _monthLabel(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return key;
    final y = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 1;
    final mName = (m >= 1 && m <= 12) ? _shortMonths[m - 1] : '$m';
    final yy = (y % 100).toString().padLeft(2, '0');
    return '$mName $yy';
  }

  Future<void> _syncFromRemoteTxt(BuildContext context) async {
    final vm = widget.viewModel;
    if (!vm.githubSettings.isConfigured) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Atur repository GitHub & PAT terlebih dahulu untuk menarik isi .txt.',
          ),
        ),
      );
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GithubSettingsView(viewModel: vm),
        ),
      );
      return;
    }

    final res = await vm.pullDailyLogsFromRemoteTxt();
    if (!context.mounted) return;
    if (res != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            vm.statusMessage ??
                'Berhasil menampilkan ${res.totalEntries} tanggal dari .txt.',
          ),
        ),
      );
    } else if (vm.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(vm.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final allEntries = viewModel.dailyLogs;
        final isSyncing = viewModel.isSyncing;
        final colorScheme = Theme.of(context).colorScheme;

        if (allEntries.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EmptyStateView(
                    icon: Icons.menu_book_rounded,
                    title: 'Belum ada Logbook Harian',
                    subtitle:
                        'Catat Uraian Aktivitas, Pembelajaran yang Diperoleh, dan Kendala yang Dialami dengan format Maganghub-logbook.txt.',
                    actionLabel: 'Buat Logbook Hari Ini',
                    onAction: () => DailyLogbookFormSheet.show(
                      context,
                      viewModel: viewModel,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: isSyncing
                        ? null
                        : () => _syncFromRemoteTxt(context),
                    icon: isSyncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_download_outlined, size: 18),
                    label: Text(
                      isSyncing
                          ? 'Menarik dari .txt...'
                          : 'Tarik Semua Tanggal dari .txt',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Group counts by month for quick jump chips across all dates in .txt.
        final monthCounts = <String, int>{};
        for (final entry in allEntries) {
          final mk = _monthKey(entry.date);
          monthCounts[mk] = (monthCounts[mk] ?? 0) + 1;
        }
        final monthKeys = monthCounts.keys.toList()
          ..sort((a, b) => _newestFirst ? b.compareTo(a) : a.compareTo(b));
        final activeMonth =
            (_selectedMonthKey != null &&
                monthCounts.containsKey(_selectedMonthKey))
            ? _selectedMonthKey
            : null;

        final q = _searchQuery.trim().toLowerCase();
        final filtered = allEntries.where((entry) {
          if (activeMonth != null && _monthKey(entry.date) != activeMonth) {
            return false;
          }
          if (q.isEmpty) return true;
          final dateStr = _shortDateFmt.format(entry.date).toLowerCase();
          if (dateStr.contains(q)) return true;
          if ((entry.dateNote ?? '').toLowerCase().contains(q)) return true;
          if (entry.learning.toLowerCase().contains(q)) return true;
          if (entry.obstacles.toLowerCase().contains(q)) return true;
          return entry.activities.any((a) => a.toLowerCase().contains(q));
        }).toList();

        if (!_newestFirst) {
          filtered.sort((a, b) => a.date.compareTo(b.date));
        }

        final countText = filtered.length == allEntries.length
            ? '${allEntries.length} tanggal'
            : '${filtered.length} / ${allEntries.length} tanggal';

        return Column(
          children: [
            // Compact toolbar: total date count, search, sort order, and 1-tap Sync .txt
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withAlpha(110),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.date_range_rounded,
                          size: 14,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          countText,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (allEntries.length > 1)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: _showSearch ? 'Tutup pencarian' : 'Cari tanggal / isi',
                      onPressed: () {
                        setState(() {
                          _showSearch = !_showSearch;
                          if (!_showSearch) {
                            _searchQuery = '';
                            _searchCtrl.clear();
                          }
                        });
                      },
                      icon: Icon(
                        _showSearch
                            ? Icons.search_off_rounded
                            : Icons.search_rounded,
                        size: 20,
                      ),
                    ),
                  if (allEntries.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () =>
                            setState(() => _newestFirst = !_newestFirst),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _newestFirst
                                    ? Icons.arrow_downward_rounded
                                    : Icons.arrow_upward_rounded,
                                size: 13,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _newestFirst ? 'Terbaru' : 'Terlama',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: isSyncing
                        ? null
                        : () => _syncFromRemoteTxt(context),
                    icon: isSyncing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded, size: 16),
                    label: const Text(
                      'Sync .txt',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_showSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Cari tanggal (mis. 24/09) atau kata kunci...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
            if (monthKeys.length > 1)
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text('Semua (${allEntries.length})'),
                        labelStyle: const TextStyle(fontSize: 11.5),
                        visualDensity: VisualDensity.compact,
                        selected: activeMonth == null,
                        onSelected: (_) =>
                            setState(() => _selectedMonthKey = null),
                      ),
                    ),
                    ...monthKeys.map(
                      (mk) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            '${_monthLabel(mk)} (${monthCounts[mk]})',
                          ),
                          labelStyle: const TextStyle(fontSize: 11.5),
                          visualDensity: VisualDensity.compact,
                          selected: activeMonth == mk,
                          onSelected: (_) => setState(
                            () => _selectedMonthKey =
                                activeMonth == mk ? null : mk,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 40,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Tidak ada tanggal yang cocok dengan filter.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _selectedMonthKey = null;
                                });
                              },
                              child: const Text('Reset Filter'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _syncFromRemoteTxt(context),
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(
                          context,
                        ).copyWith(overscroll: false),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          addAutomaticKeepAlives: false,
                          addSemanticIndexes: false,
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final entry = filtered[index];
                            return Padding(
                              key: ValueKey(entry.id),
                              padding: EdgeInsets.only(
                                bottom: index == filtered.length - 1 ? 0 : 12,
                              ),
                              child: _DailyLogbookCard(
                                entry: entry,
                                onCopyTxt: () => _copy(
                                  context,
                                  viewModel.formatEntryTxt(entry),
                                  'Format .txt disalin',
                                ),
                                onOpenActions: () =>
                                    _showEntryActionsSheet(context, entry),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _copy(BuildContext context, String text, String msg) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showEntryActionsSheet(BuildContext context, DailyLogbookEntry entry) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () {
                Navigator.of(ctx).pop();
                DailyLogbookFormSheet.show(
                  context,
                  viewModel: widget.viewModel,
                  existing: entry,
                );
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                'Hapus',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _confirmDelete(context, entry);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DailyLogbookEntry entry,
  ) async {
    final dateFmt = DateFormat('dd/MM/yy');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Entri Logbook?'),
        content: Text(
          'Hapus catatan logbook tanggal ${dateFmt.format(entry.date)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.viewModel.deleteDailyLog(entry.id);
    }
  }
}

/// Ultra-lightweight logbook card with a single State managing all 3 expandable boxes.
class _DailyLogbookCard extends StatefulWidget {
  const _DailyLogbookCard({
    required this.entry,
    required this.onCopyTxt,
    required this.onOpenActions,
  });

  final DailyLogbookEntry entry;
  final VoidCallback onCopyTxt;
  final VoidCallback onOpenActions;

  @override
  State<_DailyLogbookCard> createState() => _DailyLogbookCardState();
}

class _DailyLogbookCardState extends State<_DailyLogbookCard> {
  static final DateFormat _dateFmt = DateFormat('dd/MM/yy');
  static const _shortDays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  // Bitmask for sections 0 (activities), 1 (learning), 2 (obstacles).
  int _animatedMask = 0;
  int _expandedMask = 0;

  bool _isAnimated(int idx) => (_animatedMask & (1 << idx)) != 0;
  bool _isExpanded(int idx) => (_expandedMask & (1 << idx)) != 0;

  String _readableDateLabel(DateTime d) {
    final dayName = _shortDays[(d.weekday - 1).clamp(0, 6)];
    final monthName = _shortMonths[(d.month - 1).clamp(0, 11)];
    return '$dayName, ${d.day} $monthName ${d.year}';
  }

  void _toggleSection(int idx) {
    final bit = 1 << idx;
    if ((_animatedMask & bit) == 0) {
      setState(() => _animatedMask |= bit);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _expandedMask |= bit);
      });
      return;
    }
    setState(() => _expandedMask ^= bit);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bodyStyle = theme.textTheme.bodySmall?.copyWith(height: 1.4);
    final labelBaseStyle = theme.textTheme.labelMedium;
    final entry = widget.entry;
    final dateStr = _dateFmt.format(entry.date);
    final readableDate = _readableDateLabel(entry.date);
    final learningText = entry.learning.trim().isEmpty
        ? '-'
        : entry.learning.trim();
    final obstaclesText = entry.obstacles.trim().isEmpty
        ? '-'
        : entry.obstacles.trim();

    final activitiesPreview = entry.activities.isEmpty
        ? '-'
        : entry.activities.take(3).map((a) => '• $a').join('\n');

    final blueAccent = isDark
        ? const Color(0xFF60A5FA)
        : const Color(0xFF1D4ED8);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
              .withAlpha(200),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryIndigo,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          dateStr,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    readableDate,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                SyncStatusBadge(status: entry.syncStatus),
                const SizedBox(width: 6),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onCopyTxt,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onOpenActions,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            if (entry.dateNote != null && entry.dateNote!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.accentAmber.withAlpha(24),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.accentAmber.withAlpha(80)),
                ),
                child: Text(
                  entry.dateNote!.trim(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? const Color(0xFFFBBF24)
                        : AppTheme.accentAmber,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _buildSectionBox(
              index: 0,
              icon: Icons.checklist_rounded,
              title: 'Uraian Aktivitas',
              accentColor: blueAccent,
              bgColor: isDark
                  ? const Color(0xFF1E3A8A).withAlpha(75)
                  : const Color(0xFFEFF6FF),
              borderColor: const Color(0xFF3B82F6).withAlpha(65),
              labelBaseStyle: labelBaseStyle,
              bodyStyle: bodyStyle,
              collapsedText: activitiesPreview,
              expandedBuilder: () => entry.activities.isEmpty
                  ? Text('-', style: bodyStyle)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: entry.activities
                          .map(
                            (act) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(
                                      top: 6,
                                      right: 8,
                                    ),
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: blueAccent,
                                    ),
                                  ),
                                  Expanded(child: Text(act, style: bodyStyle)),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
            const SizedBox(height: 8),
            _buildSectionBox(
              index: 1,
              icon: Icons.lightbulb_outline_rounded,
              title: 'Pembelajaran yang Diperoleh',
              accentColor: AppTheme.accentEmerald,
              bgColor: isDark
                  ? const Color(0xFF064E3B).withAlpha(80)
                  : const Color(0xFFECFDF5),
              borderColor: AppTheme.accentEmerald.withAlpha(60),
              labelBaseStyle: labelBaseStyle,
              bodyStyle: bodyStyle,
              collapsedText: learningText,
              expandedBuilder: () => Text(learningText, style: bodyStyle),
            ),
            const SizedBox(height: 8),
            _buildSectionBox(
              index: 2,
              icon: Icons.warning_amber_rounded,
              title: 'Kendala yang Dialami',
              accentColor: AppTheme.accentAmber,
              bgColor: isDark
                  ? const Color(0xFF78350F).withAlpha(75)
                  : const Color(0xFFFFFBEB),
              borderColor: AppTheme.accentAmber.withAlpha(65),
              labelBaseStyle: labelBaseStyle,
              bodyStyle: bodyStyle,
              collapsedText: obstaclesText,
              expandedBuilder: () => Text(obstaclesText, style: bodyStyle),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionBox({
    required int index,
    required IconData icon,
    required String title,
    required Color accentColor,
    required Color bgColor,
    required Color borderColor,
    required TextStyle? labelBaseStyle,
    required TextStyle? bodyStyle,
    required String collapsedText,
    required Widget Function() expandedBuilder,
  }) {
    final animated = _isAnimated(index);
    final expanded = _isExpanded(index);
    final previewWidget = Text(
      collapsedText,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: bodyStyle,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: labelBaseStyle?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (animated)
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 200),
                firstCurve: Curves.easeOut,
                secondCurve: Curves.easeOut,
                sizeCurve: Curves.easeOutCubic,
                crossFadeState: expanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: previewWidget,
                secondChild: expandedBuilder(),
              )
            else
              previewWidget,
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _toggleSection(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        expanded ? 'Tutup detail' : 'Lihat detail',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(width: 2),
                      if (animated)
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: accentColor,
                          ),
                        )
                      else
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: accentColor,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
