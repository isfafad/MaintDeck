import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../data/services/logbook_distribution_service.dart';
import '../../../../domain/models/logbook_distribution.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';

/// Visual styling metadata (icon & accent color) for each distribution category.
class DistributionCategoryStyle {
  const DistributionCategoryStyle({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  static DistributionCategoryStyle of(LogbookDistributionCategory category) {
    return switch (category) {
      LogbookDistributionCategory.projectWebApp => const DistributionCategoryStyle(
        icon: Icons.web_rounded,
        color: AppTheme.primaryIndigo,
      ),
      LogbookDistributionCategory.serverToolsAnalysis =>
        const DistributionCategoryStyle(
          icon: Icons.analytics_outlined,
          color: AppTheme.accentViolet,
        ),
      LogbookDistributionCategory.serverDeployment =>
        const DistributionCategoryStyle(
          icon: Icons.rocket_launch_rounded,
          color: AppTheme.accentCyan,
        ),
      LogbookDistributionCategory.printerSupport =>
        const DistributionCategoryStyle(
          icon: Icons.print_rounded,
          color: AppTheme.accentAmber,
        ),
      LogbookDistributionCategory.networkSupport =>
        const DistributionCategoryStyle(
          icon: Icons.router_rounded,
          color: Color(0xFF0EA5E9),
        ),
      LogbookDistributionCategory.softwareSupport =>
        const DistributionCategoryStyle(
          icon: Icons.apps_rounded,
          color: AppTheme.accentEmerald,
        ),
      LogbookDistributionCategory.serverEscalationInfra =>
        const DistributionCategoryStyle(
          icon: Icons.dns_rounded,
          color: Color(0xFFDC2626),
        ),
      LogbookDistributionCategory.companyDivisionSupport =>
        const DistributionCategoryStyle(
          icon: Icons.groups_rounded,
          color: Color(0xFFEA580C),
        ),
      LogbookDistributionCategory.hardwarePcLaptop =>
        const DistributionCategoryStyle(
          icon: Icons.memory_rounded,
          color: Color(0xFF4F46E5),
        ),
    };
  }
}

/// Dialog to add or edit a Web/App system entry for `Project Web/Aplikasi`.
Future<void> showWebSystemFormDialog(
  BuildContext context, {
  required LogbookViewModel viewModel,
  WebAppSystemDefinition? existing,
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final keywordsCtrl = TextEditingController(
    text: existing != null ? existing.keywords.join(', ') : '',
  );
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(existing == null ? 'Tambah Sistem Web/Aplikasi' : 'Edit Sistem'),
      content: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Sistem / Project *',
                  hintText: 'mis. CPB, QMS, HRIS, Portal Internal',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama sistem wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: keywordsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Kata Kunci Screening (pisah koma)',
                  hintText: 'mis. cpb, modul cpb, sistem cpb',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Singkat (Opsional)',
                  hintText: 'Keterangan singkat sistem/aplikasi',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final keywords = keywordsCtrl.text
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
            await viewModel.saveWebSystem(
              id: existing?.id,
              name: nameCtrl.text.trim(),
              keywords: keywords,
              description: descCtrl.text.trim(),
            );
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );

  nameCtrl.dispose();
  keywordsCtrl.dispose();
  descCtrl.dispose();
}

/// Bottom sheet allowing the user to reassign an activity item to any category or Web system.
Future<void> showReassignDistributionSheet(
  BuildContext context, {
  required LogbookViewModel viewModel,
  required DistributedActivityItem item,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final systems = viewModel.distributionSummary.webSystemBuckets
          .map((b) => b.systemName)
          .toList();
      return SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          builder: (_, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            children: [
              Text(
                'Pindahkan Kategori Distribusi',
                style: Theme.of(
                  ctx,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(
                    ctx,
                  ).colorScheme.surfaceContainerHighest.withAlpha(120),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item.activity,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ),
              if (item.isManualOverride) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await viewModel.setDistributionOverride(item.itemKey, null);
                  },
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: const Text('Kembalikan ke Screening Otomatis'),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Kategori Operasional & Support',
                style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              ...LogbookDistributionCategory.values
                  .where((c) => !c.isWebProject)
                  .map((cat) {
                    final style = DistributionCategoryStyle.of(cat);
                    final isCurrent = item.category == cat;
                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      leading: Icon(style.icon, color: style.color, size: 20),
                      title: Text(
                        cat.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isCurrent
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      trailing: isCurrent
                          ? Icon(Icons.check_circle_rounded, color: style.color)
                          : null,
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        await viewModel.setDistributionOverride(
                          item.itemKey,
                          cat.name,
                        );
                      },
                    );
                  }),
              const Divider(height: 20),
              Text(
                'Project Web/Aplikasi (Pilih Sistem)',
                style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              ...systems.map((sysName) {
                final isCurrent =
                    item.category ==
                        LogbookDistributionCategory.projectWebApp &&
                    item.systemName?.toLowerCase() == sysName.toLowerCase();
                return ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: const Icon(
                    Icons.web_rounded,
                    color: AppTheme.primaryIndigo,
                    size: 20,
                  ),
                  title: Text(
                    sysName,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  trailing: isCurrent
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.primaryIndigo,
                        )
                      : null,
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await viewModel.setDistributionOverride(
                      item.itemKey,
                      LogbookDistributionService.encodeWebSystemOverride(
                        sysName,
                      ),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}

/// Detail page showing all date-stamped activities for a single non-web category.
class DistributionCategoryDetailView extends StatefulWidget {
  const DistributionCategoryDetailView({
    super.key,
    required this.category,
    required this.viewModel,
  });

  final LogbookDistributionCategory category;
  final LogbookViewModel viewModel;

  @override
  State<DistributionCategoryDetailView> createState() =>
      _DistributionCategoryDetailViewState();
}

class _DistributionCategoryDetailViewState
    extends State<DistributionCategoryDetailView> {
  bool _newestFirst = true;

  @override
  Widget build(BuildContext context) {
    final style = DistributionCategoryStyle.of(widget.category);

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final bucket = widget.viewModel.distributionSummary.bucketFor(
          widget.category,
        );
        final items = [...bucket.items]
          ..sort(
            (a, b) => _newestFirst
                ? b.date.compareTo(a.date)
                : a.date.compareTo(b.date),
          );

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.category.shortTitle),
            actions: [
              if (items.isNotEmpty)
                IconButton(
                  tooltip: 'Copy rekap kategori',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    final recap = widget.viewModel.formatDistributionRecap(
                      heading: widget.category.title,
                      items: items,
                      newestFirst: _newestFirst,
                    );
                    await Clipboard.setData(ClipboardData(text: recap));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Rekap distribusi disalin ke clipboard.'),
                      ),
                    );
                  },
                ),
            ],
          ),
          body: _DistributedActivityListBody(
            title: widget.category.title,
            subtitle: widget.category.subtitle,
            icon: style.icon,
            accentColor: style.color,
            items: items,
            uniqueDatesCount: bucket.uniqueDatesCount,
            newestFirst: _newestFirst,
            onToggleSort: () => setState(() => _newestFirst = !_newestFirst),
            onReassignItem: (item) => showReassignDistributionSheet(
              context,
              viewModel: widget.viewModel,
              item: item,
            ),
          ),
        );
      },
    );
  }
}

/// Dedicated page for `Project Web/Aplikasi`: lists all systems first, then drills down
/// into each system's date-stamped activity distribution and totals.
class WebProjectsDistributionView extends StatelessWidget {
  const WebProjectsDistributionView({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final summary = viewModel.distributionSummary;
        final webBucket = summary.bucketFor(
          LogbookDistributionCategory.projectWebApp,
        );
        final systems = summary.webSystemBuckets;
        final colorScheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Project Web/Aplikasi'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  onPressed: () =>
                      showWebSystemFormDialog(context, viewModel: viewModel),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Sistem',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryIndigo, AppTheme.accentCyan],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.web_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Daftar Seluruh Sistem Web & Aplikasi',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pilih salah satu sistem di bawah untuk melihat distribusi tanggal, uraian kegiatan terkait, dan totalnya.',
                      style: TextStyle(
                        color: Colors.white.withAlpha(225),
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _WhitePillStat(
                          label: '${systems.length} Sistem',
                          icon: Icons.layers_rounded,
                        ),
                        const SizedBox(width: 8),
                        _WhitePillStat(
                          label: '${webBucket.totalActivities} Kegiatan',
                          icon: Icons.checklist_rounded,
                        ),
                        const SizedBox(width: 8),
                        _WhitePillStat(
                          label: '${webBucket.uniqueDatesCount} Tanggal',
                          icon: Icons.calendar_today_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (systems.isEmpty)
                const EmptyStateView(
                  icon: Icons.web_asset_off_rounded,
                  title: 'Belum ada sistem terdaftar',
                  subtitle:
                      'Tambahkan nama sistem web/aplikasi atau sinkronkan logbook .txt untuk mendeteksi sistem secara otomatis.',
                )
              else
                ...systems.map((sysBucket) {
                  final hasItems = sysBucket.totalActivities > 0;
                  final def = sysBucket.definition;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WebSystemDetailView(
                              systemName: sysBucket.systemName,
                              viewModel: viewModel,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: hasItems
                                      ? AppTheme.primaryIndigo.withAlpha(26)
                                      : colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.developer_board_rounded,
                                  color: hasItems
                                      ? AppTheme.primaryIndigo
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            sysBucket.systemName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                        if (sysBucket.isAutoDetected)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.accentCyan
                                                  .withAlpha(26),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: const Text(
                                              'Auto',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.accentCyan,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (def != null &&
                                        def.description.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        def.description,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        _TinyMetricBadge(
                                          text:
                                              '${sysBucket.totalActivities} kegiatan',
                                          color: hasItems
                                              ? AppTheme.primaryIndigo
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 6),
                                        _TinyMetricBadge(
                                          text:
                                              '${sysBucket.uniqueDatesCount} tanggal',
                                          color: AppTheme.accentEmerald,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (def != null)
                                PopupMenuButton<String>(
                                  icon: Icon(
                                    Icons.more_vert_rounded,
                                    size: 19,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  onSelected: (action) async {
                                    if (action == 'edit') {
                                      await showWebSystemFormDialog(
                                        context,
                                        viewModel: viewModel,
                                        existing: def,
                                      );
                                    } else if (action == 'delete') {
                                      await viewModel.deleteWebSystem(def.id);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit Sistem'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Hapus Sistem'),
                                    ),
                                  ],
                                )
                              else
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

/// Detail view for a single Web/App System displaying its distributed dates & activities.
class WebSystemDetailView extends StatefulWidget {
  const WebSystemDetailView({
    super.key,
    required this.systemName,
    required this.viewModel,
  });

  final String systemName;
  final LogbookViewModel viewModel;

  @override
  State<WebSystemDetailView> createState() => _WebSystemDetailViewState();
}

class _WebSystemDetailViewState extends State<WebSystemDetailView> {
  bool _newestFirst = true;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final bucket = widget.viewModel.distributionSummary.webSystemBuckets
            .firstWhere(
              (b) =>
                  b.systemName.toLowerCase() ==
                  widget.systemName.toLowerCase(),
              orElse: () => WebSystemDistributionBucket(
                systemName: widget.systemName,
                items: const [],
              ),
            );

        final items = [...bucket.items]
          ..sort(
            (a, b) => _newestFirst
                ? b.date.compareTo(a.date)
                : a.date.compareTo(b.date),
          );

        return Scaffold(
          appBar: AppBar(
            title: Text(bucket.systemName),
            actions: [
              if (items.isNotEmpty)
                IconButton(
                  tooltip: 'Copy rekap sistem',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    final recap = widget.viewModel.formatDistributionRecap(
                      heading: 'Project Web/Aplikasi — ${bucket.systemName}',
                      items: items,
                      newestFirst: _newestFirst,
                    );
                    await Clipboard.setData(ClipboardData(text: recap));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Rekap sistem disalin ke clipboard.'),
                      ),
                    );
                  },
                ),
            ],
          ),
          body: _DistributedActivityListBody(
            title: 'Project Web/Aplikasi: ${bucket.systemName}',
            subtitle: (bucket.definition?.description.isNotEmpty ?? false)
                ? bucket.definition!.description
                : 'Distribusi uraian kegiatan & tanggal dari logbook harian',
            icon: Icons.web_rounded,
            accentColor: AppTheme.primaryIndigo,
            items: items,
            uniqueDatesCount: bucket.uniqueDatesCount,
            newestFirst: _newestFirst,
            onToggleSort: () => setState(() => _newestFirst = !_newestFirst),
            onReassignItem: (item) => showReassignDistributionSheet(
              context,
              viewModel: widget.viewModel,
              item: item,
            ),
          ),
        );
      },
    );
  }
}

/// Detail view for activities that did not match any automatic keyword rule yet.
class UncategorizedDistributionView extends StatefulWidget {
  const UncategorizedDistributionView({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<UncategorizedDistributionView> createState() =>
      _UncategorizedDistributionViewState();
}

class _UncategorizedDistributionViewState
    extends State<UncategorizedDistributionView> {
  bool _newestFirst = true;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final rawItems =
            widget.viewModel.distributionSummary.uncategorizedItems;
        final items = [...rawItems]
          ..sort(
            (a, b) => _newestFirst
                ? b.date.compareTo(a.date)
                : a.date.compareTo(b.date),
          );
        final uniqueDates = items.map((e) => e.calendarDateKey).toSet().length;

        return Scaffold(
          appBar: AppBar(title: const Text('Belum Terkategori')),
          body: _DistributedActivityListBody(
            title: 'Uraian Kegiatan Belum Terkategori',
            subtitle:
                'Ketuk tombol pindah di tiap item untuk memasukkan kegiatan ke salah satu dari 9 kategori distribusi.',
            icon: Icons.help_outline_rounded,
            accentColor: const Color(0xFF64748B),
            items: items,
            uniqueDatesCount: uniqueDates,
            newestFirst: _newestFirst,
            onToggleSort: () => setState(() => _newestFirst = !_newestFirst),
            onReassignItem: (item) => showReassignDistributionSheet(
              context,
              viewModel: widget.viewModel,
              item: item,
            ),
          ),
        );
      },
    );
  }
}

class _DistributedActivityListBody extends StatelessWidget {
  const _DistributedActivityListBody({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.items,
    required this.uniqueDatesCount,
    required this.newestFirst,
    required this.onToggleSort,
    required this.onReassignItem,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final List<DistributedActivityItem> items;
  final int uniqueDatesCount;
  final bool newestFirst;
  final VoidCallback onToggleSort;
  final ValueChanged<DistributedActivityItem> onReassignItem;

  static final DateFormat _shortDateFmt = DateFormat('dd/MM/yy');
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

  String _readableDate(DateTime d) {
    final day = _shortDays[(d.weekday - 1).clamp(0, 6)];
    final month = _shortMonths[(d.month - 1).clamp(0, 11)];
    return '$day, ${d.day} $month ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: accentColor.withAlpha(26),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: accentColor, size: 21),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _TinyMetricBadge(
                        text: 'Total: ${items.length} kegiatan',
                        color: accentColor,
                      ),
                      const SizedBox(width: 8),
                      _TinyMetricBadge(
                        text: '$uniqueDatesCount tanggal',
                        color: AppTheme.accentEmerald,
                      ),
                      const Spacer(),
                      if (items.length > 1)
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: onToggleSort,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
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
                                  newestFirst
                                      ? Icons.arrow_downward_rounded
                                      : Icons.arrow_upward_rounded,
                                  size: 13,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  newestFirst ? 'Terbaru' : 'Terlama',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const EmptyStateView(
                  icon: Icons.inbox_outlined,
                  title: 'Belum ada uraian kegiatan',
                  subtitle:
                      'Belum ditemukan uraian kegiatan logbook yang cocok dengan distribusi ini. Tarik data dari .txt atau pindahkan secara manual.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accentColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _shortDateFmt.format(item.date),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _readableDate(item.date),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                                if (item.isManualOverride)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme
                                            .surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: const Text(
                                        'Manual',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Pindahkan kategori',
                                  onPressed: () => onReassignItem(item),
                                  icon: Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 19,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(
                                    top: 6,
                                    right: 8,
                                  ),
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: accentColor,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    item.activity,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(height: 1.45),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _WhitePillStat extends StatelessWidget {
  const _WhitePillStat({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(38),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TinyMetricBadge extends StatelessWidget {
  const _TinyMetricBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
