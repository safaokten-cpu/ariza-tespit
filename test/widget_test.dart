import 'package:ariza_tespit/models/fault_guide.dart';
import 'package:ariza_tespit/models/troubleshooting_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizeTurkish normalizes Turkish accents and uppercase I', () {
    expect(
      normalizeTurkish('YILDIZ ÜÇGEN Kontaktör AŞIRI Akım İŞ'),
      'yildiz ucgen kontaktor asiri akim is',
    );
  });

  test('TroubleshootingCase tracks checkbox progress and share text', () {
    final now = DateTime(2026, 12, 22, 13, 30);
    final item = TroubleshootingCase(
      id: 1,
      title: '3 Faz Motor Çalışmıyor',
      probableFault: 'Kontaktör A2 kopuk',
      riskLevel: 'Yüksek',
      safetyAlert: 'Enerjiyi kesin',
      summary: 'Özet',
      mediaNotes: '',
      userDescription: 'Yıldız/üçgen motor çalışmıyor',
      imagePaths: const [],
      mode: 'local',
      status: CaseStatus.open,
      steps: const [
        ChecklistStepItem(
          id: 's1',
          round: 1,
          title: 'Gerilimi ölç',
          instruction: 'L1-L2-L3 ölç',
          expectedValue: '380-415V AC',
          isChecked: true,
        ),
        ChecklistStepItem(
          id: 's2',
          round: 1,
          title: 'Kontaktör A2 ucunu kontrol et',
          instruction: 'Kopuksa düzelt',
          expectedValue: '230V AC',
          foundIssue: true,
          userNote: 'A2 gevşekti sıkıldı',
        ),
      ],
      rounds: [
        FollowUpRound(
          round: 1,
          createdAt: now,
          userFeedback: 'İlk kontrol',
          imagePaths: const [],
          mode: 'local',
          summary: 'Özet',
        ),
      ],
      recommendedTools: const ['Multimetre'],
      createdAt: now,
      updatedAt: now,
    );

    expect(item.checkedCount, 1);
    expect(item.totalCount, 2);
    expect(item.progress, 0.5);

    final share = item.toShareText();
    expect(share, contains('[✓] Gerilimi ölç'));
    expect(share, contains('[ ] Kontaktör A2 ucunu kontrol et (SORUN BURADA)'));
    expect(share, contains('Not: A2 gevşekti sıkıldı'));
  });
}
