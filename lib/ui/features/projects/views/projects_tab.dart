import 'package:flutter/material.dart';

import '../../../../domain/models/logbook_distribution.dart';
import '../../../core/theme/app_theme.dart';
import '../../github_sync/views/github_settings_view.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import 'distribution_detail_views.dart';

/// Bottom Navigation `Project` tab displaying automatic logbook activity
/// distribution across all 9 categories (with old saved projects backed up & hidden).
class ProjectsTab extends StatelessWidget {
  const ProjectsTab({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  Future<void> _syncFromTxt(BuildContext context) async {
    if (!viewModel.githubSettings.isConfigured) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GithubSettingsView(viewModel: viewModel),
        ),
      );
      return;
    }
    final res = await viewModel.pullDailyLogsFromRemoteTxt();
    if (!context.mounted) return;
    if (res != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Distribusi diperbarui dari ${res.syncedFromTxt} tanggal .txt.',
          ),
        ),
      );
    } else if (viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(viewModel.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final summary = viewModel.distributionSummary;
        final colorScheme = Theme.of(context).colorScheme;
        final isSyncing = viewModel.isSyncing;

        return RefreshIndicator(
          onRefresh: () => _syncFromTxt(context),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              // Summary header card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.deepNavy, AppTheme.primaryIndigo],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(32),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.hub_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Distribusi Kegiatan Logbook',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15.5,
                                ),
                              ),
                              Text(
                                'Screening otomatis dari seluruh tanggal Logbook',
                                style: TextStyle(
                                  color: Colors.white.withAlpha(205),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white.withAlpha(38),
                            foregroundColor: Colors.white,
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
                              : () => _syncFromTxt(context),
                          icon: isSyncing
                              ? const SizedBox(
                                  width: 13,
                                  height: 13,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded, size: 15),
                          label: const Text(
                            'Sync .txt',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _HeroMetric(
                            value: '${summary.totalLogbookDates}',
                            label: 'Tanggal Logbook',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _HeroMetric(
                            value: '${summary.categorizedActivities}',
                            label: 'Uraian Terpetakan',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _HeroMetric(
                            value:
                                '${summary.activeCategoryCount}/${LogbookDistributionCategory.values.length}',
                            label: 'Kategori Terisi',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 9 Distribution Category Cards
              ...LogbookDistributionCategory.values.map((category) {
                final bucket = summary.bucketFor(category);
                final style = DistributionCategoryStyle.of(category);
                final isWeb = category.isWebProject;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DistributionCategoryCard(
                    category: category,
                    style: style,
                    totalActivities: bucket.totalActivities,
                    uniqueDates: bucket.uniqueDatesCount,
                    extraBadge: isWeb
                        ? '${summary.webSystemBuckets.length} sistem'
                        : null,
                    onTap: () {
                      if (isWeb) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WebProjectsDistributionView(
                              viewModel: viewModel,
                            ),
                          ),
                        );
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DistributionCategoryDetailView(
                              category: category,
                              viewModel: viewModel,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                );
              }),
              // Uncategorized bucket (only shown if any activity lines didn't match yet)
              if (summary.uncategorizedItems.isNotEmpty) ...[
                const SizedBox(height: 4),
                Card(
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.help_outline_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    title: const Text(
                      'Belum Terkategori',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '${summary.uncategorizedItems.length} uraian kegiatan belum masuk kategori — ketuk untuk pilah manual',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => UncategorizedDistributionView(
                          viewModel: viewModel,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(26),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withAlpha(210),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DistributionCategoryCard extends StatelessWidget {
  const _DistributionCategoryCard({
    required this.category,
    required this.style,
    required this.totalActivities,
    required this.uniqueDates,
    this.extraBadge,
    required this.onTap,
  });

  final LogbookDistributionCategory category;
  final DistributionCategoryStyle style;
  final int totalActivities;
  final int uniqueDates;
  final String? extraBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasItems = totalActivities > 0;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: hasItems
                      ? style.color.withAlpha(26)
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  style.icon,
                  color: hasItems ? style.color : colorScheme.onSurfaceVariant,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (extraBadge != null)
                          _CountChip(
                            label: extraBadge!,
                            color: AppTheme.primaryIndigo,
                          ),
                        _CountChip(
                          label: '$totalActivities kegiatan',
                          color: hasItems
                              ? style.color
                              : colorScheme.onSurfaceVariant,
                        ),
                        _CountChip(
                          label: '$uniqueDates tanggal',
                          color: hasItems
                              ? AppTheme.accentEmerald
                              : colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label, required this.color});

  final String label;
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
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
