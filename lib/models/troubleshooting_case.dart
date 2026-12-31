import 'dart:convert';

import '../l10n/app_strings.dart';

enum CaseStatus {
  open(id: 'open', label: 'Devam Ediyor'),
  resolved(id: 'resolved', label: 'Çözüldü');

  const CaseStatus({required this.id, required String label}) : _label = label;
  final String id;
  final String _label;

  String get label => AppStrings.t(id == 'resolved' ? 'resolved_status' : 'open_status').isNotEmpty
      ? AppStrings.t(id == 'resolved' ? 'resolved_status' : 'open_status')
      : _label;

  static CaseStatus fromId(String id) =>
      id == 'resolved' ? CaseStatus.resolved : CaseStatus.open;
}

class ChecklistStepItem {
  const ChecklistStepItem({
    required this.id,
    required this.round,
    required this.title,
    required this.instruction,
    required this.expectedValue,
    this.warning,
    this.isChecked = false,
    this.foundIssue = false,
    this.userNote = '',
  });

  final String id;
  final int round;
  final String title;
  final String instruction;
  final String expectedValue;
  final String? warning;
  final bool isChecked;
  final bool foundIssue;
  final String userNote;

  ChecklistStepItem copyWith({
    bool? isChecked,
    bool? foundIssue,
    String? userNote,
  }) {
    return ChecklistStepItem(
      id: id,
      round: round,
      title: title,
      instruction: instruction,
      expectedValue: expectedValue,
      warning: warning,
      isChecked: isChecked ?? this.isChecked,
      foundIssue: foundIssue ?? this.foundIssue,
      userNote: userNote ?? this.userNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'round': round,
        'title': title,
        'instruction': instruction,
        'expectedValue': expectedValue,
        if (warning != null && warning!.isNotEmpty) 'warning': warning,
        'isChecked': isChecked,
        'foundIssue': foundIssue,
        'userNote': userNote,
      };

  factory ChecklistStepItem.fromJson(Map<String, dynamic> json) {
    return ChecklistStepItem(
      id: json['id'] as String? ??
          '${json['round'] ?? 1}_${DateTime.now().microsecondsSinceEpoch}',
      round: (json['round'] as num?)?.toInt() ?? 1,
      title: json['title'] as String? ?? '',
      instruction: json['instruction'] as String? ?? '',
      expectedValue: json['expectedValue'] as String? ?? '',
      warning: json['warning'] as String?,
      isChecked: json['isChecked'] as bool? ?? false,
      foundIssue: json['foundIssue'] as bool? ?? false,
      userNote: json['userNote'] as String? ?? '',
    );
  }
}

class FollowUpRound {
  const FollowUpRound({
    required this.round,
    required this.createdAt,
    required this.userFeedback,
    required this.imagePaths,
    this.audioPath,
    required this.mode,
    required this.summary,
  });

  final int round;
  final DateTime createdAt;
  final String userFeedback;
  final List<String> imagePaths;
  final String? audioPath;
  final String mode; // 'gemini' or 'local'
  final String summary;

  Map<String, dynamic> toJson() => {
        'round': round,
        'createdAt': createdAt.toIso8601String(),
        'userFeedback': userFeedback,
        'imagePaths': imagePaths,
        if (audioPath != null) 'audioPath': audioPath,
        'mode': mode,
        'summary': summary,
      };

  factory FollowUpRound.fromJson(Map<String, dynamic> json) {
    final imgs = json['imagePaths'];
    return FollowUpRound(
      round: (json['round'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      userFeedback: json['userFeedback'] as String? ?? '',
      imagePaths: imgs is List ? imgs.map((e) => e.toString()).toList() : const [],
      audioPath: json['audioPath'] as String?,
      mode: json['mode'] as String? ?? 'local',
      summary: json['summary'] as String? ?? '',
    );
  }
}

class AnalysisPayload {
  const AnalysisPayload({
    required this.title,
    required this.probableFault,
    required this.riskLevel,
    required this.safetyAlert,
    required this.summary,
    required this.mediaNotes,
    required this.steps,
    required this.recommendedTools,
    required this.mode,
  });

  final String title;
  final String probableFault;
  final String riskLevel; // Düşük / Orta / Yüksek / Kritik
  final String safetyAlert;
  final String summary;
  final String mediaNotes;
  final List<ChecklistStepItem> steps;
  final List<String> recommendedTools;
  final String mode; // 'gemini' or 'local'
}

class TroubleshootingCase {
  const TroubleshootingCase({
    this.id,
    required this.title,
    required this.probableFault,
    required this.riskLevel,
    required this.safetyAlert,
    required this.summary,
    required this.mediaNotes,
    required this.userDescription,
    required this.imagePaths,
    this.afterImagePaths = const [],
    this.equipmentTag = '',
    this.savedToLibrary = false,
    this.audioPath,
    required this.mode,
    required this.status,
    required this.steps,
    required this.rounds,
    required this.recommendedTools,
    this.resolutionNote = '',
    this.resolvedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String title;
  final String probableFault;
  final String riskLevel;
  final String safetyAlert;
  final String summary;
  final String mediaNotes;
  final String userDescription;
  final List<String> imagePaths; // "Önce" (arıza anı) fotoğrafları
  final List<String> afterImagePaths; // "Sonra" (tamir sonrası) fotoğrafları
  final String equipmentTag; // Makine / Pano etiketi (örn. Kompresör-2)
  final bool savedToLibrary; // Çevrimdışı ekip paketine eklendi mi
  final String? audioPath;
  final String mode; // 'gemini' or 'local'
  final CaseStatus status;
  final List<ChecklistStepItem> steps;
  final List<FollowUpRound> rounds;
  final List<String> recommendedTools;
  final String resolutionNote;
  final DateTime? resolvedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get checkedCount => steps.where((s) => s.isChecked).length;
  int get totalCount => steps.length;
  int get currentRound =>
      rounds.isEmpty ? 1 : rounds.map((r) => r.round).reduce((a, b) => a > b ? a : b);
  double get progress => totalCount == 0 ? 0 : checkedCount / totalCount;
  bool get isResolved => status == CaseStatus.resolved;

  TroubleshootingCase copyWith({
    int? id,
    String? title,
    String? probableFault,
    String? riskLevel,
    String? safetyAlert,
    String? summary,
    String? mediaNotes,
    List<String>? imagePaths,
    List<String>? afterImagePaths,
    String? equipmentTag,
    bool? savedToLibrary,
    String? mode,
    CaseStatus? status,
    List<ChecklistStepItem>? steps,
    List<FollowUpRound>? rounds,
    List<String>? recommendedTools,
    String? resolutionNote,
    DateTime? resolvedAt,
    DateTime? updatedAt,
  }) {
    return TroubleshootingCase(
      id: id ?? this.id,
      title: title ?? this.title,
      probableFault: probableFault ?? this.probableFault,
      riskLevel: riskLevel ?? this.riskLevel,
      safetyAlert: safetyAlert ?? this.safetyAlert,
      summary: summary ?? this.summary,
      mediaNotes: mediaNotes ?? this.mediaNotes,
      userDescription: userDescription,
      imagePaths: imagePaths ?? this.imagePaths,
      afterImagePaths: afterImagePaths ?? this.afterImagePaths,
      equipmentTag: equipmentTag ?? this.equipmentTag,
      savedToLibrary: savedToLibrary ?? this.savedToLibrary,
      audioPath: audioPath,
      mode: mode ?? this.mode,
      status: status ?? this.status,
      steps: steps ?? this.steps,
      rounds: rounds ?? this.rounds,
      recommendedTools: recommendedTools ?? this.recommendedTools,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toDbMap() => {
        if (id != null) 'id': id,
        'title': title,
        'probable_fault': probableFault,
        'risk_level': riskLevel,
        'safety_alert': safetyAlert,
        'summary': summary,
        'media_notes': mediaNotes,
        'user_description': userDescription,
        'image_paths': jsonEncode(imagePaths),
        'after_image_paths': jsonEncode(afterImagePaths),
        'equipment_tag': equipmentTag,
        'saved_to_library': savedToLibrary ? 1 : 0,
        'audio_path': audioPath,
        'mode': mode,
        'status': status.id,
        'steps_json': jsonEncode(steps.map((s) => s.toJson()).toList()),
        'rounds_json': jsonEncode(rounds.map((r) => r.toJson()).toList()),
        'tools_json': jsonEncode(recommendedTools),
        'resolution_note': resolutionNote,
        'resolved_at': resolvedAt?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory TroubleshootingCase.fromDbMap(Map<String, dynamic> map) {
    final imgs = jsonDecode(map['image_paths'] as String? ?? '[]') as List<dynamic>;
    final afterImgs =
        jsonDecode(map['after_image_paths'] as String? ?? '[]') as List<dynamic>;
    final rawSteps = jsonDecode(map['steps_json'] as String? ?? '[]') as List<dynamic>;
    final rawRounds =
        jsonDecode(map['rounds_json'] as String? ?? '[]') as List<dynamic>;
    final rawTools = jsonDecode(map['tools_json'] as String? ?? '[]') as List<dynamic>;

    return TroubleshootingCase(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      probableFault: map['probable_fault'] as String? ?? '',
      riskLevel: map['risk_level'] as String? ?? 'Orta',
      safetyAlert: map['safety_alert'] as String? ?? '',
      summary: map['summary'] as String? ?? '',
      mediaNotes: map['media_notes'] as String? ?? '',
      userDescription: map['user_description'] as String? ?? '',
      imagePaths: imgs.map((e) => e.toString()).toList(),
      afterImagePaths: afterImgs.map((e) => e.toString()).toList(),
      equipmentTag: map['equipment_tag'] as String? ?? '',
      savedToLibrary: (map['saved_to_library'] as int? ?? 0) == 1,
      audioPath: map['audio_path'] as String?,
      mode: map['mode'] as String? ?? 'local',
      status: CaseStatus.fromId(map['status'] as String? ?? 'open'),
      steps: rawSteps
          .map((e) => ChecklistStepItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      rounds: rawRounds
          .map((e) => FollowUpRound.fromJson(e as Map<String, dynamic>))
          .toList(),
      recommendedTools: rawTools.map((e) => e.toString()).toList(),
      resolutionNote: map['resolution_note'] as String? ?? '',
      resolvedAt: map['resolved_at'] != null
          ? DateTime.tryParse(map['resolved_at'] as String)
          : null,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  String toShareText() {
    final buffer = StringBuffer()
      ..writeln('⚡ ${AppStrings.t('app_title').toUpperCase()} — ${title.toUpperCase()}');
    if (equipmentTag.trim().isNotEmpty) {
      buffer.writeln('${AppStrings.t('pdf_machine')}: ${equipmentTag.trim()}');
    }
    buffer
      ..writeln(
        AppStrings.t('share_status_line', {
          's': status.label,
          'r': riskLevel,
          'm': mode == 'gemini' ? 'Gemini AI' : AppStrings.t('offline_engine'),
        }),
      )
      ..writeln(AppStrings.t('share_progress', {'c': checkedCount, 't': totalCount}))
      ..writeln()
      ..writeln(AppStrings.t('share_issue', {'v': userDescription}))
      ..writeln(AppStrings.t('share_probable', {'v': probableFault}));
    if (recommendedTools.isNotEmpty) {
      buffer.writeln(AppStrings.t('share_tools', {'v': recommendedTools.join(', ')}));
    }
    buffer
      ..writeln()
      ..writeln('⚠️ ${AppStrings.t('share_safety', {'v': safetyAlert})}')
      ..writeln()
      ..writeln(AppStrings.t('share_steps'));

    int? lastRound;
    for (final step in steps) {
      if (step.round != lastRound && currentRound > 1) {
        buffer.writeln(AppStrings.t('share_round', {'n': step.round}));
        lastRound = step.round;
      }
      final box = step.isChecked ? '[✓]' : '[ ]';
      final issueTag = step.foundIssue ? ' ${AppStrings.t('issue_here_tag')}' : '';
      buffer.writeln('$box ${step.title}$issueTag');
      buffer.writeln('    ${step.instruction}');
      if (step.expectedValue.isNotEmpty) {
        buffer.writeln('    ${AppStrings.t('expected_prefix', {'v': step.expectedValue})}');
      }
      if (step.userNote.trim().isNotEmpty) {
        buffer.writeln('    ${AppStrings.t('note_prefix', {'v': step.userNote.trim()})}');
      }
    }

    if (resolutionNote.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('✅ ${AppStrings.t('share_resolution', {'v': resolutionNote.trim()})}');
    }
    buffer
      ..writeln()
      ..write(AppStrings.t('shared_footer'));
    return buffer.toString();
  }
}
