import 'sync_status.dart';

/// Daily internship/work logbook record matching the Maganghub format.
class DailyLogbookEntry {
  const DailyLogbookEntry({
    required this.id,
    required this.date,
    required this.activities,
    required this.learning,
    required this.obstacles,
    this.dateNote,
    this.projectId,
    this.networkId,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final DateTime date;
  final List<String> activities;
  final String learning;
  final String obstacles;
  final String? dateNote;
  final String? projectId;
  final String? networkId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  DailyLogbookEntry copyWith({
    String? id,
    DateTime? date,
    List<String>? activities,
    String? learning,
    String? obstacles,
    String? dateNote,
    bool clearDateNote = false,
    String? projectId,
    bool clearProjectId = false,
    String? networkId,
    bool clearNetworkId = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return DailyLogbookEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      activities: activities ?? this.activities,
      learning: learning ?? this.learning,
      obstacles: obstacles ?? this.obstacles,
      dateNote: clearDateNote ? null : (dateNote ?? this.dateNote),
      projectId: clearProjectId ? null : (projectId ?? this.projectId),
      networkId: clearNetworkId ? null : (networkId ?? this.networkId),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'activities': activities,
      'learning': learning,
      'obstacles': obstacles,
      if (dateNote != null && dateNote!.isNotEmpty) 'dateNote': dateNote,
      'projectId': projectId,
      'networkId': networkId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'syncStatus': syncStatus.name,
    };
  }

  factory DailyLogbookEntry.fromJson(Map<String, dynamic> json) {
    final rawActivities = json['activities'] as List<dynamic>? ?? [];
    return DailyLogbookEntry(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      activities: rawActivities.map((e) => e.toString()).toList(),
      learning: json['learning'] as String? ?? '',
      obstacles: json['obstacles'] as String? ?? '',
      dateNote: json['dateNote'] as String?,
      projectId: json['projectId'] as String?,
      networkId: json['networkId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      syncStatus: SyncStatus.fromNameOrDefault(json['syncStatus'] as String?),
    );
  }
}
