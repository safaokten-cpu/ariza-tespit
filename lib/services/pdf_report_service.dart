import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../l10n/app_strings.dart';
import '../models/troubleshooting_case.dart';

class PdfReportService {
  static Future<void> generateAndShareReport(
    TroubleshootingCase item,
  ) async {
    final fontRegularData =
        await rootBundle.load('assets/fonts/DejaVuSans.ttf');
    final fontBoldData =
        await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf');
    final regularFont = pw.Font.ttf(fontRegularData);
    final boldFont = pw.Font.ttf(fontBoldData);

    final beforeImages = await _loadImages(item.imagePaths, limit: 4);
    final afterImages = await _loadImages(item.afterImagePaths, limit: 4);
    final dateFmt = DateFormat('dd.MM.yyyy HH:mm');

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(
        base: regularFont,
        bold: boldFont,
      ),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // Başlık Şeridi
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#0F172A'),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      AppStrings.t('pdf_header'),
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      item.title,
                      style: pw.TextStyle(
                        color: PdfColor.fromHex('#38BDF8'),
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      item.status.label.toUpperCase(),
                      style: pw.TextStyle(
                        color: item.isResolved
                            ? PdfColor.fromHex('#10B981')
                            : PdfColor.fromHex('#F59E0B'),
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      dateFmt.format(item.updatedAt),
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // Meta Tablosu
          pw.Table(
            border: pw.TableBorder.all(
              color: PdfColor.fromHex('#CBD5E1'),
              width: 0.6,
            ),
            children: [
              _metaRow(
                AppStrings.t('pdf_machine'),
                item.equipmentTag.trim().isEmpty ? '-' : item.equipmentTag,
                AppStrings.t('pdf_risk'),
                item.riskLevel,
              ),
              _metaRow(
                AppStrings.t('pdf_mode'),
                item.mode == 'gemini' ? 'Gemini AI' : AppStrings.t('offline_engine'),
                AppStrings.t('pdf_progress'),
                AppStrings.t('steps_progress_spaced', {'c': item.checkedCount, 't': item.totalCount}),
              ),
            ],
          ),
          pw.SizedBox(height: 10),

          pw.Text(
            AppStrings.t('pdf_issue'),
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          ),
          pw.SizedBox(height: 2),
          pw.Text(item.userDescription, style: const pw.TextStyle(fontSize: 9.5)),
          pw.SizedBox(height: 6),
          pw.Text(
            AppStrings.t('pdf_probable'),
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          ),
          pw.SizedBox(height: 2),
          pw.Text(item.probableFault, style: const pw.TextStyle(fontSize: 9.5)),

          if (item.safetyAlert.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FEF2F2'),
                border: pw.Border.all(color: PdfColor.fromHex('#EF4444')),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                AppStrings.t('pdf_safety_prefix', {'v': item.safetyAlert}),
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#991B1B'),
                ),
              ),
            ),
          ],

          // Kontrol Adımları
          pw.SizedBox(height: 12),
          pw.Text(
            AppStrings.t('pdf_steps_heading'),
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),
          pw.SizedBox(height: 6),
          ...item.steps.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final s = entry.value;
            final statusMark = s.isChecked ? '[✓]' : '[ ]';
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 5),
              padding: const pw.EdgeInsets.all(7),
              decoration: pw.BoxDecoration(
                color: s.foundIssue
                    ? PdfColor.fromHex('#FFFBEB')
                    : PdfColor.fromHex('#F8FAFC'),
                border: pw.Border.all(
                  color: s.foundIssue
                      ? PdfColor.fromHex('#F59E0B')
                      : PdfColor.fromHex('#CBD5E1'),
                  width: 0.6,
                ),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '$statusMark $idx. ${s.title}${s.foundIssue ? '  ${AppStrings.t('issue_here_tag')}' : ''}',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(s.instruction, style: const pw.TextStyle(fontSize: 8.5)),
                  if (s.expectedValue.isNotEmpty)
                    pw.Text(
                      AppStrings.t('expected_prefix', {'v': s.expectedValue}),
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: PdfColor.fromHex('#0369A1'),
                      ),
                    ),
                  if (s.userNote.trim().isNotEmpty)
                    pw.Text(
                      AppStrings.t('note_prefix', {'v': s.userNote.trim()}),
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontStyle: pw.FontStyle.italic,
                      ),
                    ),
                ],
              ),
            );
          }),

          if (item.resolutionNote.trim().isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(9),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#ECFDF5'),
                border: pw.Border.all(color: PdfColor.fromHex('#10B981')),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    AppStrings.t('pdf_resolution'),
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#065F46'),
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    item.resolutionNote.trim(),
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ),
            ),
          ],

          // Önce / Sonra Fotoğrafları
          if (beforeImages.isNotEmpty || afterImages.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            if (beforeImages.isNotEmpty) ...[
              pw.Text(
                AppStrings.t('pdf_photos_before'),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              ),
              pw.SizedBox(height: 6),
              pw.Wrap(
                spacing: 8,
                runSpacing: 8,
                children: beforeImages
                    .map(
                      (img) => pw.Container(
                        width: 120,
                        height: 95,
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.grey400),
                        ),
                        child: pw.Image(img, fit: pw.BoxFit.cover),
                      ),
                    )
                    .toList(),
              ),
              pw.SizedBox(height: 10),
            ],
            if (afterImages.isNotEmpty) ...[
              pw.Text(
                AppStrings.t('pdf_photos_after'),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              ),
              pw.SizedBox(height: 6),
              pw.Wrap(
                spacing: 8,
                runSpacing: 8,
                children: afterImages
                    .map(
                      (img) => pw.Container(
                        width: 120,
                        height: 95,
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            color: PdfColor.fromHex('#10B981'),
                          ),
                        ),
                        child: pw.Image(img, fit: pw.BoxFit.cover),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ],
      ),
    );

    final bytes = await doc.save();
    final tempDir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filePath = p.join(tempDir.path, 'ariza_rapor_$stamp.pdf');
    await File(filePath).writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath, mimeType: 'application/pdf')],
        subject: AppStrings.t('pdf_share_subject', {'t': item.title}),
        text: AppStrings.t('pdf_share_text', {'t': item.title}),
      ),
    );
  }

  static pw.TableRow _metaRow(
    String k1,
    String v1,
    String k2,
    String v2,
  ) {
    return pw.TableRow(
      children: [
        _cell(k1, bold: true),
        _cell(v1),
        _cell(k2, bold: true),
        _cell(v2),
      ],
    );
  }

  static pw.Widget _cell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static Future<List<pw.MemoryImage>> _loadImages(
    List<String> paths, {
    int limit = 4,
  }) async {
    final result = <pw.MemoryImage>[];
    for (final path in paths.take(limit)) {
      try {
        final f = File(path);
        if (await f.exists()) {
          final bytes = await f.readAsBytes();
          result.add(pw.MemoryImage(bytes));
        }
      } catch (_) {
        // Skip unreadable image file gracefully.
      }
    }
    return result;
  }
}
