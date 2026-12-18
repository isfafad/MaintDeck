import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../github_sync/views/github_settings_view.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import '../../logbook/views/daily_logbook_form_sheet.dart';
import '../../logbook/views/daily_logbook_tab.dart';
import '../../maintenance/views/maintenance_form_sheet.dart';
import '../../networks/views/network_form_sheet.dart';
import '../../networks/views/networks_tab.dart';
import '../../projects/views/distribution_detail_views.dart';
import '../../projects/views/projects_tab.dart';
import 'dashboard_tab.dart';

/// Main navigation shell with branded header, theme toggle, and 4 destinations.
class HomeShellView extends StatefulWidget {
  const HomeShellView({
    super.key,
    required this.viewModel,
    this.isDarkMode = false,
    this.onToggleTheme,
  });

  final LogbookViewModel viewModel;
  final bool isDarkMode;
  final VoidCallback? onToggleTheme;

  @override
  State<HomeShellView> createState() => _HomeShellViewState();
}

class _HomeShellViewState extends State<HomeShellView> {
  int _currentIndex = 0;

  static const _titles = [
    'MaintDeck',
    'Logbook & Perawatan',
    'Wi-Fi / Access Point',
    'Distribusi & Project',
  ];

  static const _subtitles = [
    'Engineering & Maganghub Companion',
    'Catatan aktivitas harian & riwayat alat',
    'Simpan SSID & sandi perangkat lokal',
    'Screening otomatis uraian dari Logbook',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        if (widget.viewModel.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final pending = widget.viewModel.pendingSyncCount;
        final colorScheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 66,
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryIndigo.withAlpha(60),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/icon/maintdeck_logo.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.primaryIndigo,
                              AppTheme.accentCyan,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _titles[_currentIndex],
                        style: Theme.of(context).appBarTheme.titleTextStyle,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _subtitles[_currentIndex],
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (widget.onToggleTheme != null)
                IconButton(
                  tooltip: widget.isDarkMode ? 'Mode Terang' : 'Mode Gelap',
                  onPressed: widget.onToggleTheme,
                  icon: Icon(
                    widget.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_outlined,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          GithubSettingsView(viewModel: widget.viewModel),
                    ),
                  ),
                  icon: Badge.count(
                    count: pending,
                    isLabelVisible: pending > 0,
                    child: const Icon(Icons.cloud_upload_outlined, size: 18),
                  ),
                  label: const Text(
                    'Sync',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          body: IndexedStack(
            index: _currentIndex,
            children: [
              RepaintBoundary(
                child: DashboardTab(
                  viewModel: widget.viewModel,
                  onNavigateTab: (idx) => setState(() => _currentIndex = idx),
                ),
              ),
              RepaintBoundary(
                child: LogbookSectionTab(viewModel: widget.viewModel),
              ),
              RepaintBoundary(
                child: NetworksTab(viewModel: widget.viewModel),
              ),
              RepaintBoundary(
                child: ProjectsTab(viewModel: widget.viewModel),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _handleFabPressed(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(
              _fabLabel(),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: colorScheme.outlineVariant.withAlpha(90),
                ),
              ),
            ),
            child: NavigationBar(
              height: 68,
              selectedIndex: _currentIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _currentIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.space_dashboard_outlined),
                  selectedIcon: Icon(Icons.space_dashboard_rounded),
                  label: 'Beranda',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded),
                  label: 'Logbook',
                ),
                NavigationDestination(
                  icon: Icon(Icons.router_outlined),
                  selectedIcon: Icon(Icons.router_rounded),
                  label: 'Wi-Fi / AP',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment_turned_in_rounded),
                  label: 'Project',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _fabLabel() {
    return switch (_currentIndex) {
      1 => 'Tambah Log',
      2 => 'Tambah AP',
      3 => 'Tambah Sistem',
      _ => 'Catat Baru',
    };
  }

  void _handleFabPressed(BuildContext context) {
    switch (_currentIndex) {
      case 1:
        _showLogbookCreateMenu(context);
      case 2:
        NetworkFormSheet.show(context, viewModel: widget.viewModel);
      case 3:
        showWebSystemFormDialog(context, viewModel: widget.viewModel);
      default:
        _showQuickCreateMenu(context);
    }
  }

  void _showLogbookCreateMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SheetOptionTile(
                icon: Icons.menu_book_rounded,
                color: AppTheme.primaryIndigo,
                title: 'Catat Logbook Harian (Maganghub)',
                subtitle: 'Uraian aktivitas, pembelajaran & kendala',
                onTap: () {
                  Navigator.of(ctx).pop();
                  DailyLogbookFormSheet.show(
                    context,
                    viewModel: widget.viewModel,
                  );
                },
              ),
              const SizedBox(height: 8),
              _SheetOptionTile(
                icon: Icons.build_circle_rounded,
                color: AppTheme.accentAmber,
                title: 'Catat Riwayat Perawatan',
                subtitle: 'Dokumentasi pengecekan atau perbaikan alat',
                onTap: () {
                  Navigator.of(ctx).pop();
                  MaintenanceFormSheet.show(
                    context,
                    viewModel: widget.viewModel,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQuickCreateMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SheetOptionTile(
                icon: Icons.menu_book_rounded,
                color: AppTheme.primaryIndigo,
                title: 'Catat Logbook Harian (Maganghub)',
                subtitle: 'Siap di-append ke Maganghub-logbook.txt',
                onTap: () {
                  Navigator.of(ctx).pop();
                  DailyLogbookFormSheet.show(
                    context,
                    viewModel: widget.viewModel,
                  );
                },
              ),
              const SizedBox(height: 8),
              _SheetOptionTile(
                icon: Icons.router_rounded,
                color: AppTheme.accentCyan,
                title: 'Simpan Wi-Fi / Access Point',
                subtitle: 'Catat SSID & password secara lokal',
                onTap: () {
                  Navigator.of(ctx).pop();
                  NetworkFormSheet.show(context, viewModel: widget.viewModel);
                },
              ),
              const SizedBox(height: 8),
              _SheetOptionTile(
                icon: Icons.web_rounded,
                color: AppTheme.accentEmerald,
                title: 'Tambah Sistem Web/Aplikasi',
                subtitle: 'Daftarkan sistem untuk screening Distribusi',
                onTap: () {
                  Navigator.of(ctx).pop();
                  showWebSystemFormDialog(context, viewModel: widget.viewModel);
                },
              ),
              const SizedBox(height: 8),
              _SheetOptionTile(
                icon: Icons.build_circle_rounded,
                color: AppTheme.accentAmber,
                title: 'Catat Riwayat Perawatan',
                subtitle: 'Temuan masalah, tindakan & jadwal cek',
                onTap: () {
                  Navigator.of(ctx).pop();
                  MaintenanceFormSheet.show(
                    context,
                    viewModel: widget.viewModel,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetOptionTile extends StatelessWidget {
  const _SheetOptionTile({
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
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withAlpha(28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
