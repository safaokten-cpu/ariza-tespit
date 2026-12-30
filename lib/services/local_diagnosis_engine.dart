import '../models/fault_guide.dart';
import '../models/troubleshooting_case.dart';
import 'database_service.dart';

class LocalDiagnosisEngine {
  static Future<AnalysisPayload> analyze({
    required String description,
    required int imageCount,
    required bool hasAudio,
    required int round,
    String? followUpFeedback,
    List<ChecklistStepItem> previousSteps = const [],
    String? reasonNote,
  }) async {
    final guides = await DatabaseService.instance.getAllGuides();
    final combinedText = normalizeTurkish(
      '$description ${followUpFeedback ?? ''}',
    );

    if (round > 1) {
      return _analyzeFollowUp(
        combinedText: combinedText,
        imageCount: imageCount,
        hasAudio: hasAudio,
        round: round,
        previousSteps: previousSteps,
        guides: guides,
        reasonNote: reasonNote,
      );
    }

    // Score each guide against normalized Turkish keywords.
    FaultGuide? bestGuide;
    var bestScore = 0;

    for (final guide in guides) {
      var score = 0;
      final titleNorm = normalizeTurkish(guide.title);
      final summaryNorm = normalizeTurkish(guide.summary);
      final tagsNorm = guide.tags.map(normalizeTurkish).toList();
      final symNorm = guide.symptoms.map(normalizeTurkish).toList();

      final queryWords = combinedText
          .split(RegExp(r'[^a-z0-9]+'))
          .where((w) => w.length >= 2)
          .toList();

      for (final word in queryWords) {
        if (tagsNorm.any((t) => t.contains(word) || word.contains(t))) {
          score += 5;
        }
        if (titleNorm.contains(word)) {
          score += 4;
        }
        if (symNorm.any((s) => s.contains(word))) {
          score += 3;
        }
        if (summaryNorm.contains(word)) {
          score += 1;
        }
      }

      // Bonus for common Turkish motor / star-delta / contactor / current phrases.
      if (guide.code == 'MTR-02' &&
          (combinedText.contains('amper') ||
              combinedText.contains('yuksek akim') ||
              combinedText.contains('asiri akim') ||
              combinedText.contains('isiniyor') ||
              combinedText.contains('termik'))) {
        score += 12;
      }
      if (guide.code == 'MTR-01' &&
          (combinedText.contains('yildiz') ||
              combinedText.contains('ucgen') ||
              combinedText.contains('calismiyor') ||
              combinedText.contains('donmuyor') ||
              combinedText.contains('a2') ||
              combinedText.contains('a1'))) {
        score += 10;
      }

      if (score > bestScore) {
        bestScore = score;
        bestGuide = guide;
      }
    }

    final mediaParts = <String>[];
    if (imageCount > 0) {
      mediaParts.add('$imageCount fotoğraf eklendi');
    }
    if (hasAudio) {
      mediaParts.add('ses notu eklendi');
    }
    final mediaNote = mediaParts.isEmpty
        ? ''
        : '${mediaParts.join(', ')}. Çevrimdışı modda görsel/ses içeriği otomatik okunamaz; gerçek görsel/ses analizi için Ayarlar\'dan Gemini API anahtarı ekleyebilirsiniz.';

    final noteSuffix = reasonNote != null && reasonNote.isNotEmpty
        ? '\n($reasonNote)'
        : '';

    if (bestGuide != null && bestScore >= 4) {
      final steps = bestGuide.steps.asMap().entries.map((entry) {
        final i = entry.key;
        final s = entry.value;
        return ChecklistStepItem(
          id: 'r${round}_${i + 1}_${DateTime.now().microsecondsSinceEpoch}',
          round: round,
          title: s.title,
          instruction: s.instruction,
          expectedValue: s.expectedValue,
          warning: s.warning,
        );
      }).toList();

      return AnalysisPayload(
        title: bestGuide.title,
        probableFault: bestGuide.causesAndFixes.isNotEmpty
            ? bestGuide.causesAndFixes.first.split('→').first.trim()
            : bestGuide.title,
        riskLevel: bestGuide.severity.label,
        safetyAlert: bestGuide.safetyWarning,
        summary: '${bestGuide.summary}$noteSuffix',
        mediaNotes: mediaNote,
        steps: steps,
        recommendedTools: bestGuide.tools,
        mode: 'local',
      );
    }

    // Generic safe electrical-electronics troubleshooting checklist
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return AnalysisPayload(
      title: 'Genel Elektrik-Elektronik Ön Teşhis',
      probableFault: 'Besleme, bağlantı kopukluğu veya aşırı yük / kısa devre',
      riskLevel: 'Orta',
      safetyAlert:
          'Ölçüm öncesi uygun KKD kullanın. Enerjisiz direnç/süreklilik ölçümü yapmadan önce kondansatörlerin deşarj olduğundan emin olun.',
      summary:
          'Girdiğiniz metin yerel rehberlerle birebir eşleşmediği için standart sistematik arıza arama adımları oluşturuldu.$noteSuffix',
      mediaNotes: mediaNote,
      steps: [
        ChecklistStepItem(
          id: 'r${round}_1_$stamp',
          round: round,
          title: 'Görsel, koku ve ısınma kontrolü yap',
          instruction:
              'Enerjiyi kesip yanık izi, erimiş klemens, şişmiş kondansatör, gevşek kablo veya kopuk yüksük ara.',
          expectedValue: 'Fiziksel hasar veya yanık izi olmamalı',
        ),
        ChecklistStepItem(
          id: 'r${round}_2_$stamp',
          round: round,
          title: 'Besleme gerilimini girişten çıkışa ölç',
          instruction:
              'Ana şalter/sigorta girişi, çıkışı ve cihaz klemensindeki AC veya DC besleme gerilimini etiket değeriyle karşılaştır.',
          expectedValue: 'Nominal değerin ±%10 aralığında dengeli gerilim',
        ),
        ChecklistStepItem(
          id: 'r${round}_3_$stamp',
          round: round,
          title: 'Sigorta, röle ve kumanda bobin uçlarını kontrol et',
          instruction:
              'Varsa sigorta sürekliliğini, termik NC (95-96) kontağını ve kontaktör/röle A1–A2 bobin uçlarını kontrol et; kopuk veya gevşekse düzelt.',
          expectedValue: 'Sağlam sigorta ve bobin uçlarında tam besleme',
        ),
        ChecklistStepItem(
          id: 'r${round}_4_$stamp',
          round: round,
          title: 'Akım çekişi ve kısa devre testi yap',
          instruction:
              'Cihaz çalışıyorsa pens ampermetreyle nominal akımla (In) karşılaştır; çalışmıyorsa enerjisiz kısa devre/izolasyon kontrolü yap.',
          expectedValue: 'Akım ≤ In, gövdeye kaçak > 1 MΩ',
        ),
      ],
      recommendedTools: ['Multimetre', 'Pens ampermetre', 'İzole tornavida'],
      mode: 'local',
    );
  }

  static AnalysisPayload _analyzeFollowUp({
    required String combinedText,
    required int imageCount,
    required bool hasAudio,
    required int round,
    required List<ChecklistStepItem> previousSteps,
    required List<FaultGuide> guides,
    String? reasonNote,
  }) {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final steps = <ChecklistStepItem>[];

    if (combinedText.contains('amper') ||
        combinedText.contains('akim') ||
        combinedText.contains('isini')) {
      steps.add(
        ChecklistStepItem(
          id: 'r${round}_amp1_$stamp',
          round: round,
          title: 'Yükü ayırarak yüksüz akımı ölç',
          instruction:
              'Kaplin/kayış veya çıkış yükünü ayırıp cihazı boşta çalıştır. Yüksüz akım normalse arıza mekanik yük veya karşı cihazdadır.',
          expectedValue: 'Boşta akım genellikle In’in %30–%45’i civarı',
        ),
      );
      steps.add(
        ChecklistStepItem(
          id: 'r${round}_amp2_$stamp',
          round: round,
          title: 'Faz dengesi ve bağlantı tipini yeniden doğrula',
          instruction:
              '3 fazda L1-L2-L3 akım ve gerilimlerini yan yana yaz. Motor etiketindeki Δ/Y voltajı ile şebeke voltajının örtüştüğünden emin ol.',
          expectedValue: 'Faz akım farkı < %10, doğru Y/Δ bağlantısı',
        ),
      );
    }

    if (combinedText.contains('bobin') ||
        combinedText.contains('a2') ||
        combinedText.contains('a1') ||
        combinedText.contains('kontaktor') ||
        combinedText.contains('voltaj yok')) {
      steps.add(
        ChecklistStepItem(
          id: 'r${round}_coil1_$stamp',
          round: round,
          title: 'Kumanda hattını tek noktadan geriye doğru takip et',
          instruction:
              'Nötr/0V referansını sabit tutup kumanda sigortası → acil stop → termik 95-96 → stop → start → yardımcı kontak → A1 hattında gerilimin nerede kesildiğini bul.',
          expectedValue: 'Kesilen noktada gerilim 0V’a düşer',
        ),
      );
      steps.add(
        ChecklistStepItem(
          id: 'r${round}_coil2_$stamp',
          round: round,
          title: 'Kontaktör bobin ve kontak direncini ölç',
          instruction:
              'Enerjiyi kesip A1-A2 bobin direncini ve kapalı güç kontaklarının direncini kontrol et.',
          expectedValue: 'Bobin açık devre olmamalı, kontak < 0.2 Ω',
        ),
      );
    }

    if (steps.isEmpty) {
      steps.addAll([
        ChecklistStepItem(
          id: 'r${round}_gen1_$stamp',
          round: round,
          title: 'Yük ve alt devreleri izole ederek test et',
          instruction:
              'Ana devreyi besleme, kumanda ve yük olarak 3 parçaya ayır; kabloları tek tek ayırıp arızanın hangi bölgede kaldığını daralt.',
          expectedValue: 'Arızalı bölüm ayrılınca değerler normale döner',
        ),
        ChecklistStepItem(
          id: 'r${round}_gen2_$stamp',
          round: round,
          title: 'Klemens, soket ve iç bağlantıları sıkılaştır',
          instruction:
              'Enerjisizken tüm vida/yüksük ve soket pinlerini hafifçe çekerek gevşek veya oksitli uç olup olmadığını doğrula.',
          expectedValue: 'Hiçbir kablo el ile çekince çıkmamalı',
        ),
        ChecklistStepItem(
          id: 'r${round}_gen3_$stamp',
          round: round,
          title: 'İzolasyon / gövde kaçağı ve sargı direnci ölç',
          instruction:
              'Fazlar arası ve her fazın toprağa (PE) olan direncini ölçerek gizli kısa devre veya kaçak olup olmadığını kontrol et.',
          expectedValue: 'Sargılar/hatlar dengeli, gövdeye > 1 MΩ',
        ),
      ]);
    }

    final mediaNotes = (imageCount > 0 || hasAudio)
        ? 'Takip turunda ${imageCount > 0 ? '$imageCount yeni fotoğraf' : ''}${imageCount > 0 && hasAudio ? ' ve ' : ''}${hasAudio ? 'ses notu' : ''} eklendi (görsel/ses analizi için Gemini API anahtarı gereklidir).'
        : '';

    final unchecked = previousSteps.where((s) => !s.isChecked).length;
    final suffix = unchecked > 0
        ? ' (Önceki turda işaretlenmemiş $unchecked adım kaldı.)'
        : '';
    final reasonText =
        reasonNote != null && reasonNote.isNotEmpty ? '\n($reasonNote)' : '';

    return AnalysisPayload(
      title: 'Takip Analizi ($round. Tur)',
      probableFault: 'İleri seviye izolasyon / kumanda veya yük kaynaklı arıza',
      riskLevel: 'Yüksek',
      safetyAlert:
          'İleri seviye ölçümlerde enerji kesme (LOTO) ve izolasyon kurallarına uyun.',
      summary:
          'Paylaştığınız son bulguya göre $round. tur kontrol adımları eklendi.$suffix$reasonText',
      mediaNotes: mediaNotes,
      steps: steps,
      recommendedTools: ['Multimetre', 'Pens ampermetre', 'Meger (varsa)'],
      mode: 'local',
    );
  }
}
