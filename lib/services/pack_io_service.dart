import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_strings.dart';
import '../models/fault_guide.dart';
import 'database_service.dart';

class PackIoService {
  static const int schemaVersion = 1;

  /// Exports guides (all installed or custom-only) to a JSON file and opens share sheet.
  static Future<int> exportAndSharePack({bool customOnly = false}) async {
    final guides =
        await DatabaseService.instance.getAllGuides(customOnly: customOnly);
    if (guides.isEmpty) {
      return 0;
    }

    final payload = {
      'app': 'ariza_tespit',
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'lang': AppStrings.current.code,
      'packType': customOnly ? 'team_custom' : 'all_installed',
      'guides': guides.map(_guideToExportJson).toList(),
    };

    final tempDir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final prefix = customOnly ? 'ekip_paketi' : 'ariza_paketi';
    final filePath = p.join(tempDir.path, '${prefix}_$stamp.json');
    final file = File(filePath);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath, mimeType: 'application/json')],
        subject: 'Arıza Tespit Veri Paketi ($stamp)',
        text:
            'Arıza Tespit uygulaması için ${guides.length} adet çevrimdışı arıza rehberi içeren veri paketi. Uygulamada Paketler > İçe Aktar ile yükleyebilirsiniz.',
      ),
    );
    return guides.length;
  }

  /// Picks a JSON pack file and imports its guides into SQLite.
  static Future<({int added, int updated})?> importPackFromFile() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null || picked.path == null) {
      return null;
    }

    final raw = await File(picked.path!).readAsString();
    final decoded = jsonDecode(raw);
    List<dynamic> list;
    String? packLang;
    if (decoded is Map<String, dynamic> && decoded['guides'] is List) {
      list = decoded['guides'] as List<dynamic>;
      packLang = decoded['lang'] as String?;
    } else if (decoded is List) {
      list = decoded;
    } else {
      throw const FormatException('Geçersiz arıza paketi dosyası.');
    }

    final guides = list
        .whereType<Map<String, dynamic>>()
        .map((j) => _guideFromExportJson(j, fallbackLang: packLang))
        .where((g) => g.title.trim().isNotEmpty && g.steps.isNotEmpty)
        .toList();

    if (guides.isEmpty) {
      throw const FormatException('Dosyada geçerli arıza rehberi bulunamadı.');
    }

    return DatabaseService.instance.importGuides(guides);
  }

  static Map<String, dynamic> _guideToExportJson(FaultGuide g) => {
        'code': g.code,
        'category': g.category.id,
        'title': g.title,
        'summary': g.summary,
        'symptoms': g.symptoms,
        'severity': g.severity.id,
        'voltageLevel': g.voltageLevel.id,
        'estimatedMinutes': g.estimatedMinutes,
        'tools': g.tools,
        'safetyWarning': g.safetyWarning,
        'steps': g.steps.map((s) => s.toJson()).toList(),
        'causesAndFixes': g.causesAndFixes,
        'tags': g.tags,
        'isCustom': g.isCustom,
        'lang': g.lang,
      };

  static FaultGuide _guideFromExportJson(Map<String, dynamic> j, {String? fallbackLang}) {
    List<String> strList(String key) {
      final v = j[key];
      if (v is List) return v.map((e) => e.toString()).toList();
      return const [];
    }

    final rawSteps = j['steps'] as List<dynamic>? ?? const [];
    return FaultGuide(
      code: (j['code'] as String? ??
              'IMP-${DateTime.now().millisecondsSinceEpoch % 100000}')
          .trim(),
      category: FaultCategory.fromId(j['category'] as String? ?? ''),
      title: (j['title'] as String? ?? '').trim(),
      summary: j['summary'] as String? ?? '',
      symptoms: strList('symptoms'),
      severity: FaultSeverity.fromId(j['severity'] as String? ?? ''),
      voltageLevel: VoltageLevel.fromId(j['voltageLevel'] as String? ?? ''),
      estimatedMinutes: (j['estimatedMinutes'] as num?)?.toInt() ?? 15,
      tools: strList('tools'),
      safetyWarning: j['safetyWarning'] as String? ??
          'Müdahale öncesi enerjiyi kesin ve KKD kullanın.',
      steps: rawSteps
          .whereType<Map<String, dynamic>>()
          .map(DiagnosticStep.fromJson)
          .toList(),
      causesAndFixes: strList('causesAndFixes'),
      tags: strList('tags'),
      isCustom: j['isCustom'] as bool? ?? true,
      lang: (j['lang'] as String? ?? fallbackLang ?? AppStrings.current.code).trim().isEmpty
          ? AppStrings.current.code
          : (j['lang'] as String? ?? fallbackLang ?? AppStrings.current.code).trim(),
      createdAt: DateTime.now(),
    );
  }
}
