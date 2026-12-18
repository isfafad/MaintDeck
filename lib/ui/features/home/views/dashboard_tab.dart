import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/logbook_distribution.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../github_sync/views/github_settings_view.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import '../../logbook/views/daily_logbook_form_sheet.dart';
import '../../maintenance/views/maintenance_form_sheet.dart';
import '../../networks/views/network_form_sheet.dart';

/// Rich Bento-style overview dashboard for MaintDeck.
class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.viewModel,
    required this.onNavigateTab,
  });

  final LogbookViewModel viewModel;
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final dayFmt = DateFormat('dd');
    final monthFmt = DateFormat('MMM');

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final settings = viewModel.githubSettings;
        final pending = viewModel.pendingSyncCount;
        final distribution = viewModel.distributionSummary;
        final isEmptyAll =
            viewModel.dailyLogs.isEmpty &&
            viewModel.networks.isEmpty &&
            viewModel.maintenanceLogs.isEmpty;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            _HeroGithubCard(
              isConfigured: settings.isConfigured,
              repoLabel: settings.isConfigured
                  ? '${settings.owner}/${settings.repo}'
                  : 'GitHub belum dihubungkan',
              targetFile: settings.txtFilePath,
              pendingCount: pending,
              isSyncing: viewModel.isSyncing,
              lastSyncedAt: settings.lastSyncedAt,
              onPushPressed: settings.isConfigured
                  ? () => viewModel.pushToGithub()
                  : () => _openGithubSettings(context),
              onConfigurePressed: () => _openGithubSettings(context),
            ),
            if (viewModel.errorMessage != null) ...[
              const SizedBox(height: 12),
              _AlertBanner(
                message: viewModel.errorMessage!,
                isError: true,
                onClose: viewModel.clearMessages,
              ),
            ],
            if (viewModel.statusMessage != null) ...[
              const SizedBox(height: 12),
              _AlertBanner(
                message: viewModel.statusMessage!,
                isError: false,
                onClose: viewModel.clearMessages,
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _BentoStatCard(
                    icon: Icons.menu_book_rounded,
                    accent: AppTheme.primaryIndigo,
                    label: 'Logbook',
                    value: '${viewModel.dailyLogs.length}',
                    onTap: () => onNavigateTab(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BentoStatCard(
                    icon: Icons.router_rounded,
                    accent: AppTheme.accentCyan,
                    label: 'Wi-Fi / AP',
                    value: '${viewModel.networks.length}',
                    onTap: () => onNavigateTab(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BentoStatCard(
                    icon: Icons.hub_rounded,
                    accent: AppTheme.accentEmerald,
                    label: 'Distribusi',
                    value:
                        '${distribution.activeCategoryCount}/${LogbookDistributionCategory.values.length}',
                    onTap: () => onNavigateTab(3),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _SectionTitle(
              title: 'Aksi Cepat',
              subtitle: 'Catat pekerjaan lapangan dalam satu ketukan',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.edit_note_rounded,
                    color: AppTheme.primaryIndigo,
                    title: 'Logbook Harian',
                    subtitle: 'Format Maganghub',
                    onTap: () => DailyLogbookFormSheet.show(
                      context,
                      viewModel: viewModel,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.wifi_password_rounded,
                    color: AppTheme.accentCyan,
                    title: 'Simpan AP',
                    subtitle: 'SSID & Password',
                    onTap: () =>
                        NetworkFormSheet.show(context, viewModel: viewModel),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.hub_rounded,
                    color: AppTheme.accentViolet,
                    title: 'Distribusi',
                    subtitle: 'Rekap 9 kategori',
                    onTap: () => onNavigateTab(3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.handyman_rounded,
                    color: AppTheme.accentAmber,
                    title: 'Perawatan',
                    subtitle: 'Cek & Perbaikan',
                    onTap: () => MaintenanceFormSheet.show(
                      context,
                      viewModel: viewModel,
                    ),
                  ),
                ),
              ],
            ),
            if (isEmptyAll) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryIndigo.withAlpha(18),
                      AppTheme.accentCyan.withAlpha(16),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.primaryIndigo.withAlpha(55),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryIndigo.withAlpha(30),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            color: AppTheme.primaryIndigo,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Coba dengan Data Contoh',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ingin melihat tampilan kartu Wi-Fi Access Point, Project, dan format Maganghub-logbook.txt secara langsung? Muat contoh data dalam 1 klik.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: viewModel.seedSampleData,
                      icon: const Icon(Icons.auto_awesome, size: 18),
                      label: const Text('Muat Data Contoh'),
                    ),
                  ],
                ),
              ),
            ],
            if (viewModel.dailyLogs.isNotEmpty) ...[
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: _SectionTitle(
                      title: 'Logbook Harian Terbaru',
                      subtitle: 'Catatan siap append ke GitHub',
                    ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateTab(1),
                    child: const Text('Lihat Semua'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...viewModel.dailyLogs.take(3).map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onNavigateTab(1),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 50,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryIndigo.withAlpha(22),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    dayFmt.format(entry.date),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                      color: AppTheme.primaryIndigo,
                                    ),
                                  ),
                                  Text(
                                    monthFmt.format(entry.date).toUpperCase(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10,
                                      color: AppTheme.primaryIndigo,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${entry.activities.length} aktivitas',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const Spacer(),
                                      SyncStatusBadge(status: entry.syncStatus),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    entry.activities.isNotEmpty
                                        ? entry.activities.first
                                        : entry.learning,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (viewModel.upcomingMaintenanceLogs.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _SectionTitle(
                title: 'Jadwal Perawatan Terdekat',
                subtitle: 'Pengingat pengecekan berkala perangkat',
              ),
              const SizedBox(height: 10),
              ...viewModel.upcomingMaintenanceLogs.take(3).map(
                (log) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.accentAmber.withAlpha(28),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.event_repeat_rounded,
                          color: AppTheme.accentAmber,
                        ),
                      ),
                      title: Text(
                        log.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        log.siteName.isEmpty ? log.type.label : log.siteName,
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.accentAmber.withAlpha(24),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          DateFormat('dd MMM').format(log.nextDueDate!),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            color: AppTheme.accentAmber,
                          ),
                        ),
                      ),
                      onTap: () => onNavigateTab(1),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  void _openGithubSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GithubSettingsView(viewModel: viewModel),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _HeroGithubCard extends StatelessWidget {
  const _HeroGithubCard({
    required this.isConfigured,
    required this.repoLabel,
    required this.targetFile,
    required this.pendingCount,
    required this.isSyncing,
    required this.lastSyncedAt,
    required this.onPushPressed,
    required this.onConfigurePressed,
  });

  final bool isConfigured;
  final String repoLabel;
  final String targetFile;
  final int pendingCount;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final VoidCallback onPushPressed;
  final VoidCallback onConfigurePressed;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM, HH:mm');

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withAlpha(75),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(18),
              ),
            ),
          ),
          Positioned(
            left: -20,
            bottom: -40,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.accentCyan.withAlpha(35),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(28),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isConfigured
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFFFBBF24),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isConfigured ? 'Repo Terhubung' : 'Setup Diperlukan',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Pengaturan GitHub',
                      visualDensity: VisualDensity.compact,
                      onPressed: onConfigurePressed,
                      icon: const Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  repoLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 14,
                      color: Colors.white.withAlpha(200),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '$targetFile • $pendingCount antrean baru'
                        '${lastSyncedAt != null ? ' • Sync ${dateFmt.format(lastSyncedAt!)}' : ''}',
                        style: TextStyle(
                          color: Colors.white.withAlpha(210),
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: isSyncing ? null : onPushPressed,
                    icon: isSyncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            isConfigured
                                ? Icons.cloud_upload_rounded
                                : Icons.key_rounded,
                            size: 18,
                          ),
                    label: Text(
                      isSyncing
                          ? 'Sedang Append & Push...'
                          : (isConfigured
                                ? 'Push Logbook ke GitHub'
                                : 'Atur Token PAT & Repo GitHub'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoStatCard extends StatelessWidget {
  const _BentoStatCard({
    required this.icon,
    required this.accent,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withAlpha(45)),
        boxShadow: [
          BoxShadow(
            color: accent.withAlpha(14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: accent.withAlpha(26),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accent, size: 19),
                ),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withAlpha(24),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.message,
    required this.isError,
    required this.onClose,
  });

  final String message;
  final bool isError;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final bg = isError ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5);
    final fg = isError ? const Color(0xFFB91C1C) : const Color(0xFF047857);
    final border = isError ? const Color(0xFFFECACA) : const Color(0xFFA7F3D0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onClose,
            icon: Icon(Icons.close_rounded, size: 16, color: fg),
          ),
        ],
      ),
    );
  }
}
