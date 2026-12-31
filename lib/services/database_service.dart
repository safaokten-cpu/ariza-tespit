import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../data/seed_faults.dart';
import '../l10n/app_strings.dart';
import '../models/fault_guide.dart';
import '../models/troubleshooting_case.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  static const String _dbName = 'ariza_tespit_v3.db';
  static const int _dbVersion = 3;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _safeAddColumn(
            db,
            'troubleshooting_cases',
            "after_image_paths TEXT NOT NULL DEFAULT '[]'",
          );
          await _safeAddColumn(
            db,
            'troubleshooting_cases',
            "equipment_tag TEXT NOT NULL DEFAULT ''",
          );
          await _safeAddColumn(
            db,
            'troubleshooting_cases',
            'saved_to_library INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 3) {
          await _safeAddColumn(
            db,
            'fault_guides',
            "lang TEXT NOT NULL DEFAULT 'tr'",
          );
        }
      },
    );
  }

  Future<void> _safeAddColumn(
    Database db,
    String table,
    String columnDef,
  ) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
    } catch (_) {
      // Column already exists.
    }
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE fault_guides (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL,
        category TEXT NOT NULL,
        title TEXT NOT NULL,
        summary TEXT NOT NULL,
        symptoms TEXT NOT NULL,
        severity TEXT NOT NULL,
        voltage_level TEXT NOT NULL,
        estimated_minutes INTEGER NOT NULL DEFAULT 15,
        tools TEXT NOT NULL,
        safety_warning TEXT NOT NULL,
        steps TEXT NOT NULL,
        causes_and_fixes TEXT NOT NULL,
        tags TEXT NOT NULL,
        search_blob TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        is_custom INTEGER NOT NULL DEFAULT 0,
        last_viewed_at TEXT,
        created_at TEXT NOT NULL,
        lang TEXT NOT NULL DEFAULT 'tr'
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_fault_guides_category ON fault_guides(category)',
    );

    await db.execute('''
      CREATE TABLE troubleshooting_cases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        probable_fault TEXT NOT NULL,
        risk_level TEXT NOT NULL,
        safety_alert TEXT NOT NULL,
        summary TEXT NOT NULL,
        media_notes TEXT NOT NULL,
        user_description TEXT NOT NULL,
        image_paths TEXT NOT NULL,
        after_image_paths TEXT NOT NULL DEFAULT '[]',
        equipment_tag TEXT NOT NULL DEFAULT '',
        saved_to_library INTEGER NOT NULL DEFAULT 0,
        audio_path TEXT,
        mode TEXT NOT NULL,
        status TEXT NOT NULL,
        steps_json TEXT NOT NULL,
        rounds_json TEXT NOT NULL,
        tools_json TEXT NOT NULL,
        resolution_note TEXT NOT NULL,
        resolved_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_cases_status ON troubleshooting_cases(status)',
    );
  }

  // --- Offline Category Data Packs (Kategori Veri Paketleri) ---

  Future<int> installCategoryPack(FaultCategory category) async {
    final db = await database;
    final items = getSeedFaultGuidesForLang(AppStrings.current.code).where((g) => g.category == category).toList();
    await db.transaction((txn) async {
      await txn.delete(
        'fault_guides',
        where: 'category = ? AND is_custom = 0',
        whereArgs: [category.id],
      );
      for (final guide in items) {
        await txn.insert('fault_guides', guide.toDbMap());
      }
    });
    return items.length;
  }

  Future<void> removeCategoryPack(FaultCategory category) async {
    final db = await database;
    await db.delete(
      'fault_guides',
      where: 'category = ? AND is_custom = 0',
      whereArgs: [category.id],
    );
  }

  Future<void> installAllPacks() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('fault_guides', where: 'is_custom = 0');
      for (final guide in getSeedFaultGuidesForLang(AppStrings.current.code)) {
        await txn.insert('fault_guides', guide.toDbMap());
      }
    });
  }


  /// Automatically syncs installed built-in (non-custom) packs to [langCode].
  /// Keeps user/team custom guides untouched.
  Future<void> syncBuiltInPacksForLanguage(String langCode) async {
    final db = await database;
    final catRows = await db.rawQuery(
      'SELECT DISTINCT category FROM fault_guides WHERE is_custom = 0',
    );
    if (catRows.isEmpty) return;

    final installedCats = catRows
        .map((r) => FaultCategory.fromId(r['category'] as String? ?? ''))
        .toSet();
    final targetGuides = getSeedFaultGuidesForLang(langCode);

    await db.transaction((txn) async {
      await txn.delete('fault_guides', where: 'is_custom = 0');
      for (final guide in targetGuides) {
        if (installedCats.contains(guide.category)) {
          await txn.insert('fault_guides', guide.toDbMap());
        }
      }
    });
  }

  Future<Map<FaultCategory, int>> getInstalledCategoryCounts() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT category, COUNT(*) as cnt FROM fault_guides WHERE is_custom = 1 OR lang = ? GROUP BY category',
      [AppStrings.current.code],
    );
    final result = <FaultCategory, int>{};
    for (final row in rows) {
      final cat = FaultCategory.fromId(row['category'] as String? ?? '');
      result[cat] = (row['cnt'] as int?) ?? 0;
    }
    return result;
  }

  Future<int> getCustomGuideCount() async {
    final db = await database;
    return Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM fault_guides WHERE is_custom = 1',
          ),
        ) ??
        0;
  }

  int getAvailablePackCount(FaultCategory category) {
    return getSeedFaultGuidesForLang(AppStrings.current.code).where((g) => g.category == category).length;
  }

  Future<bool> hasAnyPackInstalled() async {
    final db = await database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM fault_guides'),
        ) ??
        0;
    return count > 0;
  }

  /// Saves a resolved case into the offline FaultGuide library as a team guide.
  Future<FaultGuide> saveCustomGuideFromCase({
    required TroubleshootingCase caseItem,
    required FaultCategory category,
    String? customTitle,
  }) async {
    final db = await database;
    final existingCustom = await getCustomGuideCount();
    final code = 'EKP-${(existingCustom + 1).toString().padLeft(3, '0')}';

    final severity = switch (caseItem.riskLevel.toLowerCase()) {
      final s when s.contains('kritik') => FaultSeverity.critical,
      final s when s.contains('yüksek') || s.contains('yuksek') =>
        FaultSeverity.high,
      final s when s.contains('düşük') || s.contains('dusuk') =>
        FaultSeverity.low,
      _ => FaultSeverity.medium,
    };

    final steps = caseItem.steps
        .map(
          (s) => DiagnosticStep(
            title: s.title,
            instruction: s.userNote.trim().isNotEmpty
                ? '${s.instruction}\n(Saha notu: ${s.userNote.trim()})'
                : s.instruction,
            expectedValue: s.expectedValue,
            warning: s.warning,
          ),
        )
        .toList();

    final causes = <String>[
      if (caseItem.probableFault.trim().isNotEmpty)
        caseItem.resolutionNote.trim().isNotEmpty
            ? '${caseItem.probableFault.trim()} → ${caseItem.resolutionNote.trim()}'
            : caseItem.probableFault.trim(),
      for (final s in caseItem.steps.where((st) => st.foundIssue))
        'Sorun bulunan adım: ${s.title}${s.userNote.trim().isNotEmpty ? ' (${s.userNote.trim()})' : ''}',
    ];

    final tags = <String>[
      'ekip',
      category.shortLabel.toLowerCase(),
      if (caseItem.equipmentTag.trim().isNotEmpty)
        caseItem.equipmentTag.trim().toLowerCase(),
      ...normalizeTurkish(caseItem.userDescription)
          .split(RegExp(r'[^a-z0-9]+'))
          .where((w) => w.length >= 3)
          .take(6),
    ];

    final guide = FaultGuide(
      code: code,
      category: category,
      title: (customTitle != null && customTitle.trim().isNotEmpty)
          ? customTitle.trim()
          : caseItem.title,
      summary: caseItem.resolutionNote.trim().isNotEmpty
          ? '${caseItem.summary} Çözüm: ${caseItem.resolutionNote.trim()}'
          : caseItem.summary,
      symptoms: [caseItem.userDescription],
      severity: severity,
      voltageLevel: VoltageLevel.mixed,
      estimatedMinutes: 15,
      tools: caseItem.recommendedTools.isEmpty
          ? const ['Multimetre']
          : caseItem.recommendedTools,
      safetyWarning: caseItem.safetyAlert.isEmpty
          ? 'Müdahale öncesi enerjiyi kesin ve KKD kullanın.'
          : caseItem.safetyAlert,
      steps: steps,
      causesAndFixes: causes,
      tags: tags.toSet().toList(),
      isCustom: true,
      createdAt: DateTime.now(),
    );

    final id = await db.insert('fault_guides', guide.copyWith(lang: AppStrings.current.code).toDbMap());
    return guide.copyWith(id: id);
  }

  /// Imports guides from a shared JSON pack. Updates existing guides with same code.
  Future<({int added, int updated})> importGuides(
    List<FaultGuide> guides,
  ) async {
    final db = await database;
    var added = 0;
    var updated = 0;

    await db.transaction((txn) async {
      for (final guide in guides) {
        final existing = await txn.query(
          'fault_guides',
          columns: ['id'],
          where: 'code = ? AND lang = ?',
          whereArgs: [guide.code, guide.lang],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          final id = existing.first['id'] as int;
          await txn.update(
            'fault_guides',
            guide.copyWith(id: id).toDbMap(),
            where: 'id = ?',
            whereArgs: [id],
          );
          updated++;
        } else {
          await txn.insert('fault_guides', guide.toDbMap());
          added++;
        }
      }
    });

    return (added: added, updated: updated);
  }

  // --- Cases (Analiz & Onay Kutucuklu Arıza Kayıtları) ---

  Future<int> insertCase(TroubleshootingCase item) async {
    final db = await database;
    return db.insert('troubleshooting_cases', item.toDbMap());
  }

  Future<void> updateCase(TroubleshootingCase item) async {
    final db = await database;
    await db.update(
      'troubleshooting_cases',
      item.copyWith(updatedAt: DateTime.now()).toDbMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<List<TroubleshootingCase>> getCases({
    CaseStatus? status,
    String query = '',
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (status != null) {
      whereParts.add('status = ?');
      args.add(status.id);
    }

    final rows = await db.query(
      'troubleshooting_cases',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereParts.isEmpty ? null : args,
      orderBy: 'updated_at DESC',
    );
    final items = rows.map(TroubleshootingCase.fromDbMap).toList();

    final normQ = normalizeTurkish(query.trim());
    if (normQ.isEmpty) return items;

    return items.where((item) {
      final hay = normalizeTurkish(
        '${item.title} ${item.equipmentTag} ${item.userDescription} ${item.probableFault} ${item.resolutionNote}',
      );
      return hay.contains(normQ);
    }).toList();
  }

  Future<List<String>> getRecentEquipmentTags({int limit = 8}) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT DISTINCT equipment_tag
      FROM troubleshooting_cases
      WHERE equipment_tag IS NOT NULL AND TRIM(equipment_tag) != ''
      ORDER BY updated_at DESC
      LIMIT ?
      ''',
      [limit],
    );
    return rows
        .map((r) => (r['equipment_tag'] as String? ?? '').trim())
        .where((t) => t.isNotEmpty)
        .toList();
  }

  Future<void> deleteCase(int id) async {
    final db = await database;
    await db.delete(
      'troubleshooting_cases',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Installed Offline Guides ---

  Future<List<FaultGuide>> getAllGuides({bool customOnly = false, String? lang}) async {
    final db = await database;
    final activeLang = lang ?? AppStrings.current.code;
    final rows = await db.query(
      'fault_guides',
      where: customOnly ? 'is_custom = 1' : '(is_custom = 1 OR lang = ?)',
      whereArgs: customOnly ? null : [activeLang],
      orderBy: 'is_custom DESC, category ASC, code ASC',
    );
    return rows.map(FaultGuide.fromDbMap).toList();
  }

  Future<List<FaultGuide>> searchGuides({
    String query = '',
    FaultCategory? category,
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];

    whereParts.add('(is_custom = 1 OR lang = ?)');
    args.add(AppStrings.current.code);

    if (category != null) {
      whereParts.add('category = ?');
      args.add(category.id);
    }

    final normalized = normalizeTurkish(query.trim());
    if (normalized.isNotEmpty) {
      for (final token
          in normalized.split(RegExp(r'\s+')).where((t) => t.isNotEmpty)) {
        whereParts.add('search_blob LIKE ?');
        args.add('%$token%');
      }
    }

    final rows = await db.query(
      'fault_guides',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereParts.isEmpty ? null : args,
      orderBy: 'is_custom DESC, category ASC, code ASC',
    );
    return rows.map(FaultGuide.fromDbMap).toList();
  }

  Future<Map<String, int>> getStats() async {
    final db = await database;
    final guides = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM fault_guides'),
        ) ??
        0;
    final customGuides = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM fault_guides WHERE is_custom = 1',
          ),
        ) ??
        0;
    final cases = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM troubleshooting_cases'),
        ) ??
        0;
    final resolved = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM troubleshooting_cases WHERE status = 'resolved'",
          ),
        ) ??
        0;
    return {
      'guides': guides,
      'customGuides': customGuides,
      'cases': cases,
      'resolved': resolved,
    };
  }
}
