import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';

import '../l10n/app_strings.dart';
import '../models/troubleshooting_case.dart';
import 'auth_service.dart';
import 'database_service.dart';
import 'local_diagnosis_engine.dart';
import 'settings_service.dart';

/// Thrown when neither online Gemini access (Google OAuth / API key)
/// nor any offline category data pack is available.
class AuthOrPackRequiredException implements Exception {
  const AuthOrPackRequiredException(this.message);
  final String message;

  @override
  String toString() => message;
}

class DiagnosisService {
  DiagnosisService(this._settings, this._auth);

  final SettingsService _settings;
  final AuthService _auth;

  Future<AnalysisPayload> analyzeIssue({
    required String description,
    required List<String> imagePaths,
    String? audioPath,
    int round = 1,
    String? followUpFeedback,
    List<ChecklistStepItem> previousSteps = const [],
  }) async {
    final hasAnyPack = await DatabaseService.instance.hasAnyPackInstalled();
    String? onlineError;

    // 1) Signed-in Google account with OAuth Bearer token for Gemini
    if (_auth.isSignedIn) {
      final authHeaders = await _auth.getGeminiAuthHeaders(
        promptIfNecessary: true,
      );
      if (authHeaders != null) {
        try {
          return await _callGemini(
            description: description,
            imagePaths: imagePaths,
            audioPath: audioPath,
            round: round,
            followUpFeedback: followUpFeedback,
            previousSteps: previousSteps,
            oauthHeaders: authHeaders,
          );
        } catch (e) {
          onlineError = AppStrings.t('diag_oauth_err', {'e': _shortError(e)});
        }
      } else {
        onlineError = AppStrings.t('diag_oauth_unauth');
      }
    }

    // 2) Optional manual API key configured in Settings
    if (_settings.hasApiKey) {
      try {
        return await _callGemini(
          description: description,
          imagePaths: imagePaths,
          audioPath: audioPath,
          round: round,
          followUpFeedback: followUpFeedback,
          previousSteps: previousSteps,
          apiKey: _settings.apiKey,
        );
      } catch (e) {
        onlineError = AppStrings.t('diag_apikey_err', {'e': _shortError(e)});
      }
    }

    // 3) Offline category packs installed on device
    if (hasAnyPack) {
      return LocalDiagnosisEngine.analyze(
        description: description,
        imageCount: imagePaths.length,
        hasAudio: audioPath != null,
        round: round,
        followUpFeedback: followUpFeedback,
        previousSteps: previousSteps,
        reasonNote: onlineError ??
            AppStrings.t('diag_offline_note'),
      );
    }

    // 4) Neither Gemini access nor offline data pack is available
    throw AuthOrPackRequiredException(
      onlineError != null
          ? AppStrings.t('diag_no_pack_with_err', {'e': onlineError})
          : AppStrings.t('diag_no_pack_msg'),
    );
  }

  Future<AnalysisPayload> _callGemini({
    required String description,
    required List<String> imagePaths,
    String? audioPath,
    required int round,
    String? followUpFeedback,
    required List<ChecklistStepItem> previousSteps,
    Map<String, String>? oauthHeaders,
    String? apiKey,
  }) async {
    final model = _settings.geminiModel;
    final uri = Uri.parse(
      oauthHeaders != null
          ? 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent'
          : 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
    );

    final parts = <Map<String, dynamic>>[];

    final prompt = _buildPrompt(
      description: description,
      round: round,
      followUpFeedback: followUpFeedback,
      previousSteps: previousSteps,
      imageCount: imagePaths.length,
      hasAudio: audioPath != null,
    );
    parts.add({'text': prompt});

    for (final path in imagePaths) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final mimeType = lookupMimeType(path) ?? 'image/jpeg';
        parts.add({
          'inline_data': {
            'mime_type': mimeType,
            'data': base64Encode(bytes),
          },
        });
      }
    }

    if (audioPath != null && audioPath.isNotEmpty) {
      final file = File(audioPath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        if (bytes.length < 12 * 1024 * 1024) {
          final mimeType = _resolveAudioMime(audioPath);
          parts.add({
            'inline_data': {
              'mime_type': mimeType,
              'data': base64Encode(bytes),
            },
          });
        }
      }
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (oauthHeaders != null) ...oauthHeaders,
    };

    final body = jsonEncode({
      'contents': [
        {'role': 'user', 'parts': parts},
      ],
      'generationConfig': {
        'temperature': 0.2,
        'responseMimeType': 'application/json',
      },
    });

    final response = await http
        .post(uri, headers: headers, body: body)
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('Boş AI yanıtı');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final respParts = content?['parts'] as List<dynamic>?;
    final text = respParts
            ?.map((e) => (e as Map<String, dynamic>)['text']?.toString() ?? '')
            .join('\n')
            .trim() ??
        '';
    if (text.isEmpty) {
      throw Exception('AI metni alınamadı');
    }

    final jsonText = _extractJsonObject(text);
    final parsed = jsonDecode(jsonText) as Map<String, dynamic>;

    final rawSteps = parsed['steps'] as List<dynamic>? ?? const [];
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final steps = rawSteps.asMap().entries.map((entry) {
      final i = entry.key;
      final item = entry.value as Map<String, dynamic>;
      return ChecklistStepItem(
        id: 'g_r${round}_${i + 1}_$stamp',
        round: round,
        title: item['title']?.toString() ?? AppStrings.t('diag_step_fallback', {'n': i + 1}),
        instruction: item['instruction']?.toString() ?? '',
        expectedValue: item['expectedValue']?.toString() ?? '',
        warning: item['warning']?.toString(),
      );
    }).toList();

    if (steps.isEmpty) {
      throw Exception('Adım listesi boş döndü');
    }

    final tools = (parsed['recommendedTools'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();

    return AnalysisPayload(
      title: parsed['title']?.toString() ?? AppStrings.t('diag_default_title'),
      probableFault: parsed['probableFault']?.toString() ?? AppStrings.t('diag_unknown'),
      riskLevel: parsed['riskLevel']?.toString() ?? AppStrings.t('sev_medium'),
      safetyAlert: parsed['safetyAlert']?.toString() ??
          AppStrings.t('diag_default_safety'),
      summary: parsed['summary']?.toString() ?? '',
      mediaNotes: parsed['mediaNotes']?.toString() ?? '',
      steps: steps,
      recommendedTools: tools,
      mode: 'gemini',
    );
  }

  String _buildPrompt({
    required String description,
    required int round,
    String? followUpFeedback,
    required List<ChecklistStepItem> previousSteps,
    required int imageCount,
    required bool hasAudio,
  }) {
    final buffer = StringBuffer()
      ..writeln(
        'Sen deneyimli bir elektrik-elektronik ve endüstriyel bakım mühendisisin.',
      )
      ..writeln(
        'Saha ekibine, verilen arıza açıklamasını ve ekli görselleri/ses kaydını analiz ederek doğrudan uygulanabilir, kısa ve net ADIM ADIM kontrol listesi (her biri onay kutucuğu olacak) çıkar.',
      )
      ..writeln('Yanıtı SADECE aşağıdaki JSON şemasında ve ${AppStrings.current.promptName} dilinde ver (Response MUST be ONLY valid JSON written in ${AppStrings.current.promptName}):')
      ..writeln('''
{
  "title": "Kısa arıza başlığı",
  "probableFault": "En muhtemel arıza sebebi",
  "riskLevel": "Düşük | Orta | Yüksek | Kritik",
  "safetyAlert": "Ölçüm/müdahale öncesi kısa ve kritik güvenlik uyarısı",
  "summary": "2-3 cümlelik net teknik özet",
  "mediaNotes": "Fotoğraf ve ses kaydından gördüğün/duyduğun somut bulgular. Ek yoksa boş bırak.",
  "recommendedTools": ["Multimetre", "Pens ampermetre"],
  "steps": [
    {
      "title": "Kısa ve net eylem başlığı (örn. Kontaktör A2 ucunu kontrol et)",
      "instruction": "Ne yapılacak ve kopuk/hatalı ise nasıl düzeltilecek",
      "expectedValue": "Beklenen ölçüm veya durum (örn. 230V AC / 380-415V AC / < 1 Ω)",
      "warning": "Sadece kritik risk varsa kısa uyarı, yoksa null"
    }
  ]
}
''')
      ..writeln(
        'Kurallar: 4 ila 7 somut adım ver. Mümkünse ölçüm noktalarını (L1-L2-L3, A1-A2, 95-96, U1-V1-W1, DC bara vb.) ve beklenen değerleri belirt. Teknisyenin sahada tik atarak ilerleyeceğini unutma.',
      )
      ..writeln()
      ..writeln('Arıza açıklaması: $description')
      ..writeln(
        'Ekler: $imageCount fotoğraf, ${hasAudio ? '1 ses kaydı' : 'ses yok'}.',
      );

    if (round > 1) {
      buffer
        ..writeln()
        ..writeln('Bu $round. takip turudur! Önceki adımlar aşağıdadır:')
        ..writeln('Önceki adımları TEKRAR ETME; yeni bulguya göre bir sonraki daraltıcı kontrol adımlarını üret.');
      for (final s in previousSteps) {
        final state = s.isChecked ? '[YAPILDI]' : '[YAPILMADI]';
        final issue = s.foundIssue ? ' [SORUN BURADA]' : '';
        final note = s.userNote.trim().isNotEmpty ? ' | Not: ${s.userNote}' : '';
        buffer.writeln('- $state$issue ${s.title}$note');
      }
      buffer.writeln('Yeni kullanıcı bulgusu: ${followUpFeedback ?? ''}');
    }

    return buffer.toString();
  }

  String _extractJsonObject(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      return trimmed;
    }
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return trimmed.substring(start, end + 1);
    }
    return trimmed;
  }

  String _resolveAudioMime(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.wav')) return 'audio/wav';
    if (lower.endsWith('.mp3')) return 'audio/mp3';
    if (lower.endsWith('.ogg')) return 'audio/ogg';
    if (lower.endsWith('.flac')) return 'audio/flac';
    if (lower.endsWith('.aac')) return 'audio/aac';
    if (lower.endsWith('.m4a') || lower.endsWith('.mp4')) return 'audio/mp4';
    return lookupMimeType(path) ?? 'audio/mp4';
  }

  String _shortError(Object error) {
    final text = error.toString().replaceFirst('Exception: ', '');
    return text.length > 60 ? '${text.substring(0, 60)}...' : text;
  }
}
