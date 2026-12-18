import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/repositories/logbook_repository.dart';
import '../../../../data/services/github_api_service.dart';
import '../../../../data/services/logbook_distribution_service.dart';
import '../../../../data/services/maganghub_formatter.dart';
import '../../../../domain/models/daily_logbook_entry.dart';
import '../../../../domain/models/github_settings.dart';
import '../../../../domain/models/logbook_bundle.dart';
import '../../../../domain/models/logbook_distribution.dart';
import '../../../../domain/models/maintenance_log.dart';
import '../../../../domain/models/network_entry.dart';
import '../../../../domain/models/project_entry.dart';
import '../../../../domain/models/sync_status.dart';

/// ViewModel coordinating MaintDeck logbook state, Wi-Fi AP vault, distribution, and GitHub push.
class LogbookViewModel extends ChangeNotifier {
  LogbookViewModel({
    required LogbookRepository repository,
    MaganghubLogbookFormatter? formatter,
    LogbookDistributionService? distributionService,
  }) : _repository = repository,
       _formatter = formatter ?? MaganghubLogbookFormatter(),
       _distributionService =
           distributionService ?? LogbookDistributionService();

  final LogbookRepository _repository;
  final MaganghubLogbookFormatter _formatter;
  final LogbookDistributionService _distributionService;
  static const Uuid _uuid = Uuid();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _statusMessage;
  String? get statusMessage => _statusMessage;

  List<DailyLogbookEntry>? _cachedDailyLogs;
  List<MaintenanceLog>? _cachedMaintenanceLogs;
  LogbookDistributionSummary? _cachedDistribution;
  int? _cachedPendingCount;
  LogbookBundle? _lastCachedBundle;

  void _ensureCacheFresh() {
    final current = _repository.bundle;
    if (identical(current, _lastCachedBundle)) return;
    _lastCachedBundle = current;

    final sortedDaily = [...current.dailyLogs]
      ..sort((a, b) => b.date.compareTo(a.date));
    _cachedDailyLogs = List.unmodifiable(sortedDaily);
    _cachedPendingCount = sortedDaily
        .where((e) => e.syncStatus != SyncStatus.synced)
        .length;

    final sortedMaint = [...current.maintenanceLogs]
      ..sort((a, b) => b.performedAt.compareTo(a.performedAt));
    _cachedMaintenanceLogs = List.unmodifiable(sortedMaint);

    _cachedDistribution = _distributionService.buildDistribution(
      dailyLogs: sortedDaily,
      configuredSystems: current.webSystems,
      manualOverrides: current.distributionOverrides,
    );
  }

  List<DailyLogbookEntry> get dailyLogs {
    _ensureCacheFresh();
    return _cachedDailyLogs!;
  }

  LogbookDistributionSummary get distributionSummary {
    _ensureCacheFresh();
    return _cachedDistribution!;
  }

  List<WebAppSystemDefinition> get configuredWebSystems => List.unmodifiable(
    _repository.bundle.webSystems.isNotEmpty
        ? _repository.bundle.webSystems
        : LogbookDistributionService.defaultWebSystems,
  );

  List<ProjectEntry> get archivedProjects =>
      List.unmodifiable(_repository.bundle.archivedProjects);

  List<NetworkEntry> get networks =>
      List.unmodifiable(_repository.bundle.networks);

  List<ProjectEntry> get projects =>
      List.unmodifiable(_repository.bundle.projects);

  List<MaintenanceLog> get maintenanceLogs {
    _ensureCacheFresh();
    return _cachedMaintenanceLogs!;
  }

  GithubSettings get githubSettings => _repository.bundle.githubSettings;

  int get pendingSyncCount {
    _ensureCacheFresh();
    return _cachedPendingCount!;
  }

  List<DailyLogbookEntry> get pendingDailyLogs =>
      dailyLogs.where((e) => e.syncStatus != SyncStatus.synced).toList();

  int get completedProjectsCount =>
      projects.where((p) => p.status == ProjectStatus.completed).length;

  int get activeProjectsCount =>
      projects.where((p) => p.status == ProjectStatus.inProgress).length;

  List<MaintenanceLog> get upcomingMaintenanceLogs {
    final withDue =
        maintenanceLogs.where((m) => m.nextDueDate != null).toList()
          ..sort((a, b) => a.nextDueDate!.compareTo(b.nextDueDate!));
    return List.unmodifiable(withDue);
  }

  NetworkEntry? findNetworkById(String? id) {
    if (id == null) return null;
    for (final n in networks) {
      if (n.id == id) return n;
    }
    return null;
  }

  ProjectEntry? findProjectById(String? id) {
    if (id == null) return null;
    for (final p in projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<MaintenanceLog> maintenanceForNetwork(String networkId) =>
      maintenanceLogs.where((m) => m.networkId == networkId).toList();

  List<MaintenanceLog> maintenanceForProject(String projectId) =>
      maintenanceLogs.where((m) => m.projectId == projectId).toList();

  String formatEntryTxt(DailyLogbookEntry entry) =>
      _formatter.formatEntryTxt(entry);

  String formatEntryMarkdown(DailyLogbookEntry entry) =>
      _formatter.formatEntryMarkdown(entry);

  String previewPendingTxt() {
    final pending = pendingDailyLogs;
    if (pending.isEmpty) return '';
    return _formatter.appendEntriesToTxt(
      existingContent: '',
      entries: pending,
    );
  }

  void clearMessages() {
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.load();
    } catch (e) {
      _errorMessage = 'Gagal memuat data lokal: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    // Silently refresh all dates from remote .txt in the background when GitHub is configured.
    if (githubSettings.isConfigured) {
      final token = await _repository.readGithubToken();
      if (token != null && token.trim().isNotEmpty) {
        // Fire-and-forget so startup stays instant and offline-first.
        pullDailyLogsFromRemoteTxt(silent: true);
      }
    }
  }

  Future<void> saveDailyLog(DailyLogbookEntry entry) async {
    await _repository.upsertDailyLog(entry);
    _statusMessage =
        'Logbook tanggal ${_formatter.formatDate(entry.date)} tersimpan.';
    _errorMessage = null;
    notifyListeners();
    await _maybeAutoPush(
      'logbook: tambah catatan ${_formatter.formatDate(entry.date)}',
    );
  }

  Future<void> deleteDailyLog(String id) async {
    await _repository.deleteDailyLog(id);
    _statusMessage = 'Entri logbook harian dihapus.';
    notifyListeners();
  }

  Future<void> saveNetwork(NetworkEntry entry) async {
    await _repository.upsertNetwork(entry);
    _statusMessage = 'Wi-Fi "${entry.ssid}" tersimpan secara lokal.';
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> deleteNetwork(String id) async {
    await _repository.deleteNetwork(id);
    _statusMessage = 'Data Wi-Fi dihapus.';
    notifyListeners();
  }

  Future<void> saveProject(ProjectEntry entry) async {
    await _repository.upsertProject(entry);
    _statusMessage = 'Project "${entry.title}" tersimpan.';
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> deleteProject(String id) async {
    await _repository.deleteProject(id);
    _statusMessage = 'Project dihapus.';
    notifyListeners();
  }

  Future<void> saveWebSystem({
    String? id,
    required String name,
    List<String> keywords = const [],
    String description = '',
  }) async {
    final cleanedName = name.trim();
    if (cleanedName.isEmpty) return;
    final sys = WebAppSystemDefinition(
      id: (id != null && id.isNotEmpty) ? id : 'sys_${_uuid.v4()}',
      name: cleanedName,
      keywords: keywords
          .map((k) => k.trim())
          .where((k) => k.isNotEmpty)
          .toList(),
      description: description.trim(),
    );
    await _repository.upsertWebSystem(sys);
    _statusMessage = 'Sistem "$cleanedName" tersimpan.';
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> deleteWebSystem(String id) async {
    await _repository.deleteWebSystem(id);
    _statusMessage = 'Sistem dihapus dari daftar.';
    notifyListeners();
  }

  Future<void> setDistributionOverride(
    String itemKey,
    String? targetValue,
  ) async {
    await _repository.setDistributionOverride(itemKey, targetValue);
    _statusMessage = targetValue == null
        ? 'Kategori dikembalikan ke screening otomatis.'
        : 'Kategori uraian kegiatan diperbarui.';
    _errorMessage = null;
    notifyListeners();
  }

  String formatDistributionRecap({
    required String heading,
    required List<DistributedActivityItem> items,
    bool newestFirst = false,
  }) {
    return _distributionService.formatRecapText(
      heading: heading,
      items: items,
      newestFirst: newestFirst,
    );
  }

  Future<void> addProjectTimelineLog(
    String projectId, {
    required DateTime date,
    required String title,
    required String description,
    String blocker = '',
    String resolution = '',
  }) async {
    final project = findProjectById(projectId);
    if (project == null) return;
    final newLog = ProjectTimelineLog(
      id: _uuid.v4(),
      date: date,
      title: title,
      description: description,
      blocker: blocker,
      resolution: resolution,
    );
    await saveProject(
      project.copyWith(timelineLogs: [...project.timelineLogs, newLog]),
    );
  }

  Future<void> addProjectAccomplishment(
    String projectId, {
    required String title,
    String notes = '',
    bool isDone = false,
  }) async {
    final project = findProjectById(projectId);
    if (project == null) return;
    final newItem = ProjectAccomplishment(
      id: _uuid.v4(),
      title: title,
      notes: notes,
      isDone: isDone,
      completedAt: isDone ? DateTime.now() : null,
    );
    await saveProject(
      project.copyWith(accomplishments: [...project.accomplishments, newItem]),
    );
  }

  Future<void> toggleAccomplishment(
    String projectId,
    String accomplishmentId,
  ) async {
    final project = findProjectById(projectId);
    if (project == null) return;
    final updatedList = project.accomplishments.map((item) {
      if (item.id != accomplishmentId) return item;
      final nextDone = !item.isDone;
      return item.copyWith(
        isDone: nextDone,
        completedAt: nextDone ? DateTime.now() : null,
      );
    }).toList();
    await saveProject(project.copyWith(accomplishments: updatedList));
  }

  Future<void> saveMaintenanceLog(MaintenanceLog entry) async {
    await _repository.upsertMaintenanceLog(entry);
    _statusMessage = 'Riwayat perawatan "${entry.title}" tersimpan.';
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> deleteMaintenanceLog(String id) async {
    await _repository.deleteMaintenanceLog(id);
    _statusMessage = 'Riwayat perawatan dihapus.';
    notifyListeners();
  }

  Future<void> saveGithubConfig({
    required GithubSettings settings,
    String? token,
  }) async {
    await _repository.saveGithubConfig(settings: settings, token: token);
    _statusMessage = 'Pengaturan GitHub tersimpan.';
    _errorMessage = null;
    notifyListeners();
  }

  Future<String?> readGithubToken() => _repository.readGithubToken();

  Future<GithubRepoInfo?> testGithubConnection() async {
    _isSyncing = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
    try {
      final info = await _repository.testGithubConnection();
      final visibility = info.isPrivate ? 'Private' : 'Public';
      _statusMessage =
          'Terhubung ke ${info.fullName} ($visibility, branch ${info.defaultBranch}).';
      return info;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<GithubPushResult?> pushToGithub({String? commitMessage}) async {
    _isSyncing = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
    try {
      final result = await _repository.pushLogbookToGithub(
        customCommitMessage: commitMessage,
      );
      final shortSha = result.commitSha.length > 7
          ? result.commitSha.substring(0, 7)
          : result.commitSha;
      _statusMessage =
          'Berhasil append & push ke ${githubSettings.owner}/${githubSettings.repo} ($shortSha).';
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<({String txtContent, String mdContent})?>
  syncMarkdownFromRemoteTxt() async {
    _isSyncing = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
    try {
      final res = await _repository.syncMarkdownFromRemoteTxt();
      final shortSha = res.result.commitSha.length > 7
          ? res.result.commitSha.substring(0, 7)
          : res.result.commitSha;
      _statusMessage =
          'Berhasil menyinkronkan ${githubSettings.mdFilePath} dari seluruh isi ${githubSettings.txtFilePath} ($shortSha).';
      return (txtContent: res.txtContent, mdContent: res.mdContent);
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<({int totalEntries, int syncedFromTxt, int localPending})?>
  pullDailyLogsFromRemoteTxt({bool silent = false}) async {
    if (!silent) {
      _isSyncing = true;
      _errorMessage = null;
      _statusMessage = null;
      notifyListeners();
    }
    try {
      final res = await _repository.pullDailyLogsFromRemoteTxt();
      if (!silent) {
        final draftSuffix = res.localPending > 0
            ? ' (${res.localPending} draf lokal tetap tersimpan)'
            : '';
        _statusMessage =
            'Sinkron ${res.syncedFromTxt} tanggal dari ${githubSettings.txtFilePath}$draftSuffix.';
      }
      return (
        totalEntries: res.totalEntries,
        syncedFromTxt: res.syncedFromTxt,
        localPending: res.localPending,
      );
    } catch (e) {
      if (!silent) {
        _errorMessage = e.toString();
      }
      return null;
    } finally {
      if (!silent) {
        _isSyncing = false;
      }
      notifyListeners();
    }
  }

  Future<({String txtContent, String mdContent})?>
  fetchRemoteLogbookPreview() async {
    _isSyncing = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
    try {
      return await _repository.fetchRemoteLogbookPreview();
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> seedSampleData() async {
    await _repository.seedSampleData();
    _statusMessage = 'Data contoh berhasil dimuat.';
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _maybeAutoPush(String commitMessage) async {
    if (!githubSettings.autoPush || !githubSettings.isConfigured) return;
    await pushToGithub(commitMessage: commitMessage);
  }
}
