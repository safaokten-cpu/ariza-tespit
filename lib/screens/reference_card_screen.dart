import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ReferenceCardView extends StatelessWidget {
  const ReferenceCardView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Yıldız / Üçgen Klemens Şeması
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Motor Klemens Şeması (Yıldız / Üçgen)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '400V şebeke için etiket 230Δ / 400Y ise YILDIZ; 400Δ / 690Y ise ÜÇGEN veya yıldız-üçgen yol verme kullanılır.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _diagramBox(
                        context,
                        title: 'Yıldız (Y)',
                        subtitle: 'Üst 3 uç köprülü',
                        isDelta: false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _diagramBox(
                        context,
                        title: 'Üçgen (Δ)',
                        subtitle: '3 dikey köprü',
                        isDelta: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.safetyAmber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Yıldız–Üçgen pano bağlantısında motor klemensinde sabit pirinç köprü TAKILMAZ; 6 uç panoya ayrı çıkarılır.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Standart Kontaktör & Termik Uç Numaraları
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kontaktör & Termik Uç Numaraları',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _refRow('A1 – A2', 'Bobin besleme uçları (24V DC / 230V AC)'),
                _refRow('L1-L2-L3 / T1-T2-T3', 'Ana güç kontak giriş / çıkış (1-3-5 / 2-4-6)'),
                _refRow('13 – 14', 'Yardımcı açık kontak (NO — mühürleme)'),
                _refRow('21 – 22', 'Yardımcı kapalı kontak (NC — kilitleme)'),
                _refRow('95 – 96', 'Termik röle kapalı kontak (NC — kumanda durdurma)'),
                _refRow('97 – 98', 'Termik röle açık kontak (NO — arıza lambası)'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Kablo Renk Standartları
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kablo Renk Standartları (IEC / TR)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _colorRow('L1 (Faz 1)', 'Kahverengi', const Color(0xFF78350F)),
                _colorRow('L2 (Faz 2)', 'Siyah', const Color(0xFF111827)),
                _colorRow('L3 (Faz 3)', 'Gri', const Color(0xFF6B7280)),
                _colorRow('N (Nötr)', 'Mavi', const Color(0xFF2563EB)),
                _colorRow('PE (Toprak)', 'Sarı – Yeşil', const Color(0xFF16A34A)),
                _colorRow('DC 24V / 0V', 'Kırmızı / Mavi (veya Kahve / Mavi)', const Color(0xFFDC2626)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Multimetre Hızlı Rehber
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.speed_rounded, color: scheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Multimetre Hızlı Referans',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _refRow('V~ (AC)', 'Şebeke / pano faz-faz (~400V) ve faz-nötr (~230V)'),
                _refRow('V⎓ (DC)', 'SMPS, PLC 24V, kart rayları (5V/3.3V) ve DC bara'),
                _refRow('Ω (Direnç)', 'Enerjisiz sargı, bobin ve direnç ölçümü'),
                _refRow('Diyot (▶|)', 'Si diyot ~0.5–0.7V | Schottky ~0.15–0.4V | Kısa: ~0.00V'),
                _refRow('İzolasyon', 'Sargı–gövde (PE) arası > 1 MΩ (tercihen meger)'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _diagramBox(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool isDelta,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          SizedBox(
            height: 104,
            width: double.infinity,
            child: CustomPaint(painter: _TerminalDiagramPainter(isDelta: isDelta)),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _refRow(String code, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 118,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              code,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppTheme.accentCyan,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(desc, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _colorRow(String role, String name, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Colors.white24),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 105,
            child: Text(
              role,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          Expanded(child: Text(name, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

class _TerminalDiagramPainter extends CustomPainter {
  _TerminalDiagramPainter({required this.isDelta});

  final bool isDelta;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cols = [w * 0.2, w * 0.5, w * 0.8];
    final topY = h * 0.28;
    final botY = h * 0.72;

    final bridgePaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    if (isDelta) {
      for (final x in cols) {
        canvas.drawLine(Offset(x, topY), Offset(x, botY), bridgePaint);
      }
    } else {
      canvas.drawLine(Offset(cols[0], topY), Offset(cols[2], topY), bridgePaint);
    }

    final nutFill = Paint()..color = const Color(0xFF334155);
    final nutStroke = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    const topLabels = ['W2', 'U2', 'V2'];
    const botLabels = ['U1', 'V1', 'W1'];

    for (var i = 0; i < 3; i++) {
      final top = Offset(cols[i], topY);
      final bot = Offset(cols[i], botY);
      canvas.drawCircle(top, 8, nutFill);
      canvas.drawCircle(top, 8, nutStroke);
      canvas.drawCircle(bot, 8, nutFill);
      canvas.drawCircle(bot, 8, nutStroke);

      _drawText(canvas, topLabels[i], Offset(cols[i], topY - 22));
      _drawText(canvas, botLabels[i], Offset(cols[i], botY + 12));
    }
  }

  void _drawText(Canvas canvas, String text, Offset center) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Color(0xFFE2E8F0),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy));
  }

  @override
  bool shouldRepaint(covariant _TerminalDiagramPainter oldDelegate) =>
      oldDelegate.isDelta != isDelta;
}
