import 'daily_logbook_entry.dart';
import 'github_settings.dart';
import 'logbook_distribution.dart';
import 'maintenance_log.dart';
import 'network_entry.dart';
import 'project_entry.dart';

/// Complete local snapshot of all logbook entities and non-secret settings.
class LogbookBundle {
  const LogbookBundle({
    this.dailyLogs = const [],
    this.networks = const [],
    this.projects = const [],
    this.archivedProjects = const [],
    this.maintenanceLogs = const [],
    this.githubSettings = const GithubSettings(),
    this.webSystems = const [],
    this.distributionOverrides = const {},
  });

  final List<DailyLogbookEntry> dailyLogs;
  final List<NetworkEntry> networks;
  final List<ProjectEntry> projects;

  /// Safe local backup of previously saved projects (hidden from the active UI).
  final List<ProjectEntry> archivedProjects;
  final List<MaintenanceLog> maintenanceLogs;
  final GithubSettings githubSettings;

  /// User-managed Web/App system list for `Project Web/Aplikasi` screening.
  final List<WebAppSystemDefinition> webSystems;

  /// Optional manual category/system override per activity (`itemKey` -> target).
  final Map<String, String> distributionOverrides;

  LogbookBundle copyWith({
    List<DailyLogbookEntry>? dailyLogs,
    List<NetworkEntry>? networks,
    List<ProjectEntry>? projects,
    List<ProjectEntry>? archivedProjects,
    List<MaintenanceLog>? maintenanceLogs,
    GithubSettings? githubSettings,
    List<WebAppSystemDefinition>? webSystems,
    Map<String, String>? distributionOverrides,
  }) {
    return LogbookBundle(
      dailyLogs: dailyLogs ?? this.dailyLogs,
      networks: networks ?? this.networks,
      projects: projects ?? this.projects,
      archivedProjects: archivedProjects ?? this.archivedProjects,
      maintenanceLogs: maintenanceLogs ?? this.maintenanceLogs,
      githubSettings: githubSettings ?? this.githubSettings,
      webSystems: webSystems ?? this.webSystems,
      distributionOverrides:
          distributionOverrides ?? this.distributionOverrides,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dailyLogs': dailyLogs.map((e) => e.toJson()).toList(),
      'networks': networks.map((e) => e.toJson()).toList(),
      'projects': projects.map((e) => e.toJson()).toList(),
      'archivedProjects': archivedProjects.map((e) => e.toJson()).toList(),
      'maintenanceLogs': maintenanceLogs.map((e) => e.toJson()).toList(),
      'githubSettings': githubSettings.toJson(),
      'webSystems': webSystems.map((e) => e.toJson()).toList(),
      'distributionOverrides': distributionOverrides,
    };
  }

  factory LogbookBundle.fromJson(Map<String, dynamic> json) {
    final rawDaily = json['dailyLogs'] as List<dynamic>? ?? [];
    final rawNetworks = json['networks'] as List<dynamic>? ?? [];
    final rawProjects = json['projects'] as List<dynamic>? ?? [];
    final rawArchivedProjects =
        json['archivedProjects'] as List<dynamic>? ?? [];
    final rawMaintenance = json['maintenanceLogs'] as List<dynamic>? ?? [];
    final rawSettings = json['githubSettings'] as Map<String, dynamic>?;
    final rawWebSystems = json['webSystems'] as List<dynamic>? ?? [];
    final rawOverrides =
        json['distributionOverrides'] as Map<String, dynamic>? ?? {};

    return LogbookBundle(
      dailyLogs: rawDaily
          .map((e) => DailyLogbookEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      networks: rawNetworks
          .map((e) => NetworkEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      projects: rawProjects
          .map((e) => ProjectEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      archivedProjects: rawArchivedProjects
          .map((e) => ProjectEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      maintenanceLogs: rawMaintenance
          .map((e) => MaintenanceLog.fromJson(e as Map<String, dynamic>))
          .toList(),
      githubSettings: rawSettings != null
          ? GithubSettings.fromJson(rawSettings)
          : const GithubSettings(),
      webSystems: rawWebSystems
          .map(
            (e) => WebAppSystemDefinition.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      distributionOverrides: rawOverrides.map(
        (key, value) => MapEntry(key, value.toString()),
      ),
    );
  }
}
