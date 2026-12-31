import 'dart:convert';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

enum FaultCategory {
  powerSupply(
    id: 'power_supply',
    label: 'Güç Kaynakları',
    shortLabel: 'Güç & SMPS',
    description: 'SMPS, adaptör, UPS, regülatör ve şarj devreleri',
    icon: Icons.bolt_rounded,
    color: Color(0xFF0EA5E9),
  ),
  wiringPanel(
    id: 'wiring_panel',
    label: 'Tesisat & Pano',
    shortLabel: 'Tesisat',
    description: 'Sigorta, kaçak akım rölesi, priz, topraklama ve pano',
    icon: Icons.electrical_services_rounded,
    color: Color(0xFFF59E0B),
  ),
  motorDrive(
    id: 'motor_drive',
    label: 'Motor & Sürücü',
    shortLabel: 'Motor / VFD',
    description: 'Asenkron/DC motor, inverter/VFD, kontaktör ve termik',
    icon: Icons.settings_input_component_rounded,
    color: Color(0xFF8B5CF6),
  ),
  pcbElectronics(
    id: 'pcb_electronics',
    label: 'PCB & Elektronik Kart',
    shortLabel: 'PCB Kart',
    description: 'Kısa devre, kapasitör, MOSFET, lehim ve voltaj yolu',
    icon: Icons.memory_rounded,
    color: Color(0xFF10B981),
  ),
  applianceHvac(
    id: 'appliance_hvac',
    label: 'Beyaz Eşya & Klima',
    shortLabel: 'Cihazlar',
    description: 'Klima, kombi, çamaşır/bulaşık makinesi kart ve sensör',
    icon: Icons.home_repair_service_rounded,
    color: Color(0xFFEC4899),
  ),
  automationSensor(
    id: 'automation_sensor',
    label: 'Sensör & Otomasyon',
    shortLabel: 'PLC / Sensör',
    description: 'PLC, RS485/Modbus, 4-20mA, optokuplör ve EMI',
    icon: Icons.sensors_rounded,
    color: Color(0xFF14B8A6),
  );

  const FaultCategory({
    required this.id,
    required String label,
    required String shortLabel,
    required String description,
    required this.icon,
    required this.color,
  })  : _label = label,
        _shortLabel = shortLabel,
        _description = description;

  final String id;
  final String _label;
  final String _shortLabel;
  final String _description;
  final IconData icon;
  final Color color;

  String get label => AppStrings.t('cat_$id').isNotEmpty ? AppStrings.t('cat_$id') : _label;
  String get shortLabel => AppStrings.t('cat_${id}_short').isNotEmpty ? AppStrings.t('cat_${id}_short') : _shortLabel;
  String get description => AppStrings.t('cat_${id}_desc').isNotEmpty ? AppStrings.t('cat_${id}_desc') : _description;

  static FaultCategory fromId(String id) {
    return FaultCategory.values.firstWhere(
      (c) => c.id == id,
      orElse: () => FaultCategory.pcbElectronics,
    );
  }
}

enum FaultSeverity {
  low(id: 'low', label: 'Düşük', color: Color(0xFF10B981)),
  medium(id: 'medium', label: 'Orta', color: Color(0xFF0EA5E9)),
  high(id: 'high', label: 'Yüksek', color: Color(0xFFF59E0B)),
  critical(id: 'critical', label: 'Kritik', color: Color(0xFFEF4444));

  const FaultSeverity({
    required this.id,
    required String label,
    required this.color,
  }) : _label = label;

  final String id;
  final String _label;
  final Color color;

  String get label => AppStrings.t('sev_$id').isNotEmpty ? AppStrings.t('sev_$id') : _label;

  static FaultSeverity fromId(String id) {
    return FaultSeverity.values.firstWhere(
      (s) => s.id == id,
      orElse: () => FaultSeverity.medium,
    );
  }
}

enum VoltageLevel {
  lowDc(id: 'low_dc', label: 'Düşük DC (≤48V)'),
  ac220(id: 'ac_220', label: '230V AC'),
  ac380(id: 'ac_380', label: '400V Trifaze'),
  mixed(id: 'mixed', label: 'Karma (AC/DC)');

  const VoltageLevel({required this.id, required String label}) : _label = label;

  final String id;
  final String _label;

  String get label => AppStrings.t('volt_$id').isNotEmpty ? AppStrings.t('volt_$id') : _label;

  static VoltageLevel fromId(String id) {
    return VoltageLevel.values.firstWhere(
      (v) => v.id == id,
      orElse: () => VoltageLevel.mixed,
    );
  }
}

class DiagnosticStep {
  const DiagnosticStep({
    required this.title,
    required this.instruction,
    required this.expectedValue,
    this.warning,
  });

  final String title;
  final String instruction;
  final String expectedValue;
  final String? warning;

  Map<String, dynamic> toJson() => {
        'title': title,
        'instruction': instruction,
        'expectedValue': expectedValue,
        if (warning != null) 'warning': warning,
      };

  factory DiagnosticStep.fromJson(Map<String, dynamic> json) {
    return DiagnosticStep(
      title: json['title'] as String? ?? '',
      instruction: json['instruction'] as String? ?? '',
      expectedValue: json['expectedValue'] as String? ?? '',
      warning: json['warning'] as String?,
    );
  }
}

class FaultGuide {
  const FaultGuide({
    this.id,
    required this.code,
    required this.category,
    required this.title,
    required this.summary,
    required this.symptoms,
    required this.severity,
    required this.voltageLevel,
    required this.estimatedMinutes,
    required this.tools,
    required this.safetyWarning,
    required this.steps,
    required this.causesAndFixes,
    required this.tags,
    this.isFavorite = false,
    this.isCustom = false,
    this.lastViewedAt,
    this.createdAt,
    this.lang = 'tr',
  });

  final int? id;
  final String code;
  final FaultCategory category;
  final String title;
  final String summary;
  final List<String> symptoms;
  final FaultSeverity severity;
  final VoltageLevel voltageLevel;
  final int estimatedMinutes;
  final List<String> tools;
  final String safetyWarning;
  final List<DiagnosticStep> steps;
  final List<String> causesAndFixes;
  final List<String> tags;
  final bool isFavorite;
  final bool isCustom;
  final DateTime? lastViewedAt;
  final DateTime? createdAt;
  final String lang;

  FaultGuide copyWith({
    int? id,
    bool? isFavorite,
    DateTime? lastViewedAt,
    String? lang,
  }) {
    return FaultGuide(
      id: id ?? this.id,
      code: code,
      category: category,
      title: title,
      summary: summary,
      symptoms: symptoms,
      severity: severity,
      voltageLevel: voltageLevel,
      estimatedMinutes: estimatedMinutes,
      tools: tools,
      safetyWarning: safetyWarning,
      steps: steps,
      causesAndFixes: causesAndFixes,
      tags: tags,
      isFavorite: isFavorite ?? this.isFavorite,
      isCustom: isCustom,
      lastViewedAt: lastViewedAt ?? this.lastViewedAt,
      createdAt: createdAt,
      lang: lang ?? this.lang,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'category': category.id,
      'title': title,
      'summary': summary,
      'symptoms': jsonEncode(symptoms),
      'severity': severity.id,
      'voltage_level': voltageLevel.id,
      'estimated_minutes': estimatedMinutes,
      'tools': jsonEncode(tools),
      'safety_warning': safetyWarning,
      'steps': jsonEncode(steps.map((s) => s.toJson()).toList()),
      'causes_and_fixes': jsonEncode(causesAndFixes),
      'tags': tags.join(', '),
      'search_blob': _buildSearchBlob(),
      'is_favorite': isFavorite ? 1 : 0,
      'is_custom': isCustom ? 1 : 0,
      'last_viewed_at': lastViewedAt?.toIso8601String(),
      'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      'lang': lang,
    };
  }

  String _buildSearchBlob() {
    final buffer = StringBuffer()
      ..write(code)
      ..write(' ')
      ..write(category.label)
      ..write(' ')
      ..write(title)
      ..write(' ')
      ..write(summary)
      ..write(' ')
      ..write(symptoms.join(' '))
      ..write(' ')
      ..write(causesAndFixes.join(' '))
      ..write(' ')
      ..write(tools.join(' '))
      ..write(' ')
      ..write(tags.join(' '));
    return normalizeTurkish(buffer.toString());
  }

  factory FaultGuide.fromDbMap(Map<String, dynamic> map) {
    final rawSteps = jsonDecode(map['steps'] as String? ?? '[]') as List<dynamic>;
    final rawSymptoms =
        jsonDecode(map['symptoms'] as String? ?? '[]') as List<dynamic>;
    final rawTools = jsonDecode(map['tools'] as String? ?? '[]') as List<dynamic>;
    final rawCauses =
        jsonDecode(map['causes_and_fixes'] as String? ?? '[]') as List<dynamic>;
    final rawTags = (map['tags'] as String? ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return FaultGuide(
      id: map['id'] as int?,
      code: map['code'] as String? ?? '',
      category: FaultCategory.fromId(map['category'] as String? ?? ''),
      title: map['title'] as String? ?? '',
      summary: map['summary'] as String? ?? '',
      symptoms: rawSymptoms.map((e) => e.toString()).toList(),
      severity: FaultSeverity.fromId(map['severity'] as String? ?? ''),
      voltageLevel: VoltageLevel.fromId(map['voltage_level'] as String? ?? ''),
      estimatedMinutes: map['estimated_minutes'] as int? ?? 15,
      tools: rawTools.map((e) => e.toString()).toList(),
      safetyWarning: map['safety_warning'] as String? ?? '',
      steps: rawSteps
          .map((e) => DiagnosticStep.fromJson(e as Map<String, dynamic>))
          .toList(),
      causesAndFixes: rawCauses.map((e) => e.toString()).toList(),
      tags: rawTags,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      isCustom: (map['is_custom'] as int? ?? 0) == 1,
      lastViewedAt: map['last_viewed_at'] != null
          ? DateTime.tryParse(map['last_viewed_at'] as String)
          : null,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
      lang: (map['lang'] as String? ?? 'tr').trim().isEmpty
          ? 'tr'
          : (map['lang'] as String).trim(),
    );
  }

  String toShareText() {
    final buffer = StringBuffer()
      ..writeln('⚡ $code — $title')
      ..writeln('Kategori: ${category.label} | Ciddiyet: ${severity.label}')
      ..writeln('Gerilim: ${voltageLevel.label}')
      ..writeln()
      ..writeln('Özet: $summary')
      ..writeln()
      ..writeln('⚠️ Güvenlik Uyarısı: $safetyWarning')
      ..writeln()
      ..writeln('Gerekli Aletler: ${tools.join(', ')}')
      ..writeln()
      ..writeln('Adım Adım Teşhis:');
    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      buffer
        ..writeln('${i + 1}. ${step.title}')
        ..writeln('   ${step.instruction}')
        ..writeln('   Beklenen: ${step.expectedValue}');
      if (step.warning != null && step.warning!.isNotEmpty) {
        buffer.writeln('   Dikkat: ${step.warning}');
      }
    }
    buffer
      ..writeln()
      ..writeln('Olası Nedenler ve Çözümler:');
    for (final cause in causesAndFixes) {
      buffer.writeln('• $cause');
    }
    buffer
      ..writeln()
      ..write('Arıza Tespit uygulaması ile paylaşıldı.');
    return buffer.toString();
  }
}

/// Normalizes Turkish characters and case for accent-insensitive search.
String normalizeTurkish(String input) {
  return input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'i')
      .replaceAll('ı', 'i')
      .replaceAll('Ğ', 'g')
      .replaceAll('ğ', 'g')
      .replaceAll('Ü', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('Ş', 's')
      .replaceAll('ş', 's')
      .replaceAll('Ö', 'o')
      .replaceAll('ö', 'o')
      .replaceAll('Ç', 'c')
      .replaceAll('ç', 'c')
      .toLowerCase();
}
