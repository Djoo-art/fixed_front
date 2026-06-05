import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/dataset_provider_uml.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class ExportReportsPage extends StatefulWidget {
  const ExportReportsPage({super.key});

  @override
  State<ExportReportsPage> createState() => _ExportReportsPageState();
}

class _ExportReportsPageState extends State<ExportReportsPage> {

  //word
      Future<void> _exportWord(dynamic activeModel, dynamic dataset, dynamic auth, LanguageProvider lang) async {
      final taskType = activeModel?.taskType ?? '—';
      final isRegression = taskType == 'regression';
      final modelName = activeModel?.name ?? '—';
      final datasetName = dataset?.name ?? activeModel?.datasetName ?? '—';
      final author = activeModel?.ownerName ?? auth?.currentChercheur?.name ?? '—';
      final dateStr = '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}';

      final buf = StringBuffer();

      // RTF header
      buf.write(r'{\rtf1\ansi\deff0');
      buf.write(r'{\fonttbl{\f0 Calibri;}{\f1 Calibri Light;}}');
      buf.write(r'{\colortbl;\red26\green79\blue160;\red55\blue55\blue55;}');
      buf.write('\n');

      void addTitle(String text) {
        buf.write(r'{\f1\fs36\b\cf1 ');
        buf.write(text.replaceAll('&', '\\&'));
        buf.write(r'\par\par}');
      }

      void addHeading(String text) {
        buf.write(r'{\f1\fs28\b\cf1 ');
        buf.write(text);
        buf.write(r'\par\pard\brdrb\brdrs\brdrw10\brsp20\par}');
      }

      void addParagraph(String text) {
        buf.write(r'{\f0\fs22 ');
        buf.write(text.replaceAll('\n', r'\par '));
        buf.write(r'\par\par}');
      }

      void addRow(String label, String value) {
        buf.write(r'{\f0\fs22\b ');
        buf.write(label);
        buf.write(r': \b0 ');
        buf.write(value);
        buf.write(r'\par}');
      }

      // Cover
      addTitle('OceanXplain Analysis Report');
      addParagraph('Model: $modelName\nDataset: $datasetName\nDate: $dateStr\nAuthor: $author');

      // Executive Summary
      if (_sectionState['executive_summary'] == true) {
        addHeading('Executive Summary');
        addParagraph(_buildExecutiveSummary(lang, activeModel, dataset));
      }

      // Dataset Overview
      if (_sectionState['dataset_overview'] == true) {
        addHeading('Dataset Overview');
        addRow('Dataset', datasetName);
        addRow('Samples', '${dataset?.rowCount ?? '—'}');
        addRow('Features', '${dataset?.features?.length ?? activeModel?.featureImportance?.length ?? '—'}');
        addRow('Task Type', '${taskType[0].toUpperCase()}${taskType.substring(1)}');
        addRow('Target Variable', '${dataset?.targetVariable ?? '—'}');
        buf.write(r'\par');
      }

      // Model Architecture
      if (_sectionState['model_architecture'] == true && activeModel != null) {
        addHeading('Model Architecture & Hyperparameters');
        addRow('Algorithm', activeModel.modelType ?? '—');
        if (activeModel.hyperparameters != null) {
          for (final e in (activeModel.hyperparameters as Map<String, dynamic>).entries) {
            addRow(e.key, e.value.toString());
          }
        }
        buf.write(r'\par');
      }

      // Metrics
      if (_sectionState['training_results'] == true) {
        addHeading('Training Results & Metrics');
        if (isRegression) {
          addRow('R²', activeModel?.r2?.toStringAsFixed(4) ?? '—');
          addRow('MAE', activeModel?.mae?.toStringAsFixed(4) ?? '—');
          addRow('MSE', activeModel?.mse?.toStringAsFixed(4) ?? '—');
          addRow('RMSE', activeModel?.rmse?.toStringAsFixed(4) ?? '—');
        } else {
          addRow('Accuracy', activeModel?.bestAccuracy != null ? '${(activeModel.bestAccuracy! * 100).toStringAsFixed(1)}%' : '—');
          addRow('Precision', activeModel?.precision != null ? '${(activeModel.precision! * 100).toStringAsFixed(1)}%' : '—');
          addRow('Recall', activeModel?.recall != null ? '${(activeModel.recall! * 100).toStringAsFixed(1)}%' : '—');
          addRow('F1-Score', activeModel?.f1Score?.toStringAsFixed(4) ?? '—');
          addRow('AUC', activeModel?.auc?.toStringAsFixed(4) ?? '—');
        }
        buf.write(r'\par');
      }

      // XAI
      if (_sectionState['xai_explanations'] == true) {
        addHeading('XAI Insights');
        addParagraph(_buildXaiInsights(lang, activeModel));
        final fi = activeModel?.featureImportance as List<Map<String, dynamic>>?;
        if (fi != null && fi.isNotEmpty) {
          final sorted = [...fi]..sort((a, b) =>
              ((b['importance'] as num?)?.toDouble() ?? 0)
                  .compareTo((a['importance'] as num?)?.toDouble() ?? 0));
          for (final item in sorted.take(8)) {
            addRow(item['feature']?.toString() ?? '?',
                (item['importance'] as num?)?.toDouble().toStringAsFixed(4) ?? '—');
          }
        }
        buf.write(r'\par');
      }

      // Preprocessing
      if (_sectionState['preprocessing_steps'] == true) {
        addHeading('Data Preprocessing Steps');
        addRow('Missing Values', 'Handled via imputation or row removal');
        addRow('Feature Scaling', 'StandardScaler applied');
        addRow('Encoding', 'Categorical variables encoded before training');
        addRow('Train/Test Split', '80% training / 20% testing');
        buf.write(r'\par');
      }

      // Visualizations
      if (_sectionState['visualizations'] == true) {
        addHeading('Visualizations & Charts');
        addParagraph('See the OceanXplain platform for interactive charts. Below is the feature importance ranking:');
        final fiViz = activeModel?.featureImportance as List<Map<String, dynamic>>?;
        if (fiViz != null && fiViz.isNotEmpty) {
          final sorted = [...fiViz]..sort((a, b) =>
              ((b['importance'] as num?)?.toDouble() ?? 0)
                  .compareTo((a['importance'] as num?)?.toDouble() ?? 0));
          for (final item in sorted.take(6)) {
            addRow(item['feature']?.toString() ?? '?',
                (item['importance'] as num?)?.toDouble().toStringAsFixed(4) ?? '—');
          }
        }
        buf.write(r'\par');
      }

      // Geographic map
      if (_sectionState['geographic_map'] == true) {
        addHeading('Geographic Distribution Map');
        addParagraph('Navigate to the Geospatial Map module in OceanXplain to view and export the geographic distribution of your dataset.');
        buf.write(r'\par');
      }

      // Conclusions
      if (_sectionState['conclusions'] == true) {
        addHeading('Conclusions & Recommendations');
        addParagraph(
          'The $modelName model demonstrated ${isRegression ? 'strong predictive performance on the regression task' : 'reliable classification performance'}. '
          'Further tuning of hyperparameters or additional feature engineering may improve results.',
        );
      }

      // Appendix
      if (_sectionState['appendix'] == true) {
        addHeading('Appendix — Raw Data Tables');
        addParagraph('Full feature importance scores:');
        final fiApp = activeModel?.featureImportance as List<Map<String, dynamic>>?;
        if (fiApp != null && fiApp.isNotEmpty) {
          for (final item in fiApp) {
            addRow(item['feature']?.toString() ?? '?',
                (item['importance'] as num?)?.toDouble().toStringAsFixed(6) ?? '—');
          }
        }
        addRow('Model ID', activeModel?.id?.toString() ?? '—');
        addRow('Created At', activeModel?.createdAt?.toIso8601String() ?? '—');
        addRow('Public', activeModel?.isPublic == true ? 'Yes' : 'No');
      }

      buf.write('}'); // close RTF

      final bytes = Uint8List.fromList(utf8.encode(buf.toString()));
      await FileSaver.instance.saveFile(
        name: 'OceanXplain_Report_${DateTime.now().millisecondsSinceEpoch}.doc',
        bytes: bytes,
        mimeType: MimeType.microsoftWord,
      );
    }
  //pdf functions
        Future<void> _exportPdf(dynamic activeModel, dynamic dataset, dynamic auth, LanguageProvider lang) async {
        final doc = pw.Document();
        final taskType = activeModel?.taskType ?? '—';
        final isRegression = taskType == 'regression';
        final modelName = activeModel?.name ?? '—';
        final datasetName = dataset?.name ?? activeModel?.datasetName ?? '—';
        final author = activeModel?.ownerName ?? auth?.currentChercheur?.name ?? '—';
        final dateStr = '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}';

        // Metrics
        final metrics = <String, String>{};
        if (activeModel != null) {
          if (isRegression) {
            metrics['R²'] = activeModel.r2?.toStringAsFixed(4) ?? '—';
            metrics['MAE'] = activeModel.mae?.toStringAsFixed(4) ?? '—';
            metrics['MSE'] = activeModel.mse?.toStringAsFixed(4) ?? '—';
            metrics['RMSE'] = activeModel.rmse?.toStringAsFixed(4) ?? '—';
          } else {
            metrics['Accuracy'] = activeModel.bestAccuracy != null ? '${(activeModel.bestAccuracy! * 100).toStringAsFixed(1)}%' : '—';
            metrics['Precision'] = activeModel.precision != null ? '${(activeModel.precision! * 100).toStringAsFixed(1)}%' : '—';
            metrics['Recall'] = activeModel.recall != null ? '${(activeModel.recall! * 100).toStringAsFixed(1)}%' : '—';
            metrics['F1-Score'] = activeModel.f1Score?.toStringAsFixed(4) ?? '—';
            metrics['AUC'] = activeModel.auc?.toStringAsFixed(4) ?? '—';
          }
        }

        // Feature importance
        final fi = activeModel?.featureImportance as List<Map<String, dynamic>>?;
        List<Map<String, dynamic>> topFi = [];
        if (fi != null && fi.isNotEmpty) {
          topFi = [...fi]..sort((a, b) =>
              ((b['importance'] as num?)?.toDouble() ?? 0)
                  .compareTo((a['importance'] as num?)?.toDouble() ?? 0));
          topFi = topFi.take(8).toList();
        }
        final maxFi = topFi.isNotEmpty ? (topFi.first['importance'] as num?)?.toDouble() ?? 1.0 : 1.0;

        // XAI data from provider
        final xaiPdf = Provider.of<DatasetProviderUML>(context, listen: false);
        final xaiSage = xaiPdf.xaiSage;
        final xaiPfi = xaiPdf.xaiPfi;
        final xaiShap = xaiPdf.xaiShap;
        final xaiLime = xaiPdf.xaiLime;
        final xaiPdpGrid = xaiPdf.xaiPdpGrid;
        final xaiPdpValues = xaiPdf.xaiPdpValues;
        final xaiPdpFeature = xaiPdf.xaiPdpFeature;
        final hasXai = xaiPdf.hasXaiData;

        doc.addPage(
          pw.MultiPage(
            pageFormat: selectedPaperSize == 'A4' ? PdfPageFormat.a4 : PdfPageFormat.letter,
            margin: const pw.EdgeInsets.all(40),
            header: (ctx) => pw.Container(
              decoration: const pw.BoxDecoration(
                gradient: pw.LinearGradient(colors: [PdfColors.blue800, PdfColors.lightBlue400]),
              ),
              padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('OceanXplain Analysis Report',
                    style: pw.TextStyle(color: PdfColors.white, fontSize: 20, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text('$modelName  ·  $datasetName',
                    style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 12)),
                pw.SizedBox(height: 4),
                pw.Text('📅 $dateStr   👤 $author',
                    style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 11)),
              ]),
            ),
            footer: (ctx) => pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
            ),
            build: (ctx) => [

              if (_sectionState['executive_summary'] == true) ...[
                _pdfSectionTitle('Executive Summary'),
                pw.Text(_buildExecutiveSummary(lang, activeModel, dataset),
                    style: const pw.TextStyle(fontSize: 12, lineSpacing: 4)),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['dataset_overview'] == true) ...[
                _pdfSectionTitle('Dataset Overview'),
                _pdfTable([
                  ['Dataset', datasetName],
                  ['Samples', '${dataset?.rowCount ?? '—'}'],
                  ['Features', '${dataset?.features?.length ?? activeModel?.featureImportance?.length ?? '—'}'],
                  ['Task Type', '${taskType[0].toUpperCase()}${taskType.substring(1)}'],
                  ['Target Variable', '${dataset?.targetVariable ?? '—'}'],
                ]),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['model_architecture'] == true && activeModel != null) ...[
                _pdfSectionTitle('Model Architecture & Hyperparameters'),
                _pdfTable([
                  ['Algorithm', activeModel.modelType ?? '—'],
                  if (activeModel.hyperparameters != null)
                    ...(activeModel.hyperparameters as Map<String, dynamic>)
                        .entries
                        .map((e) => [e.key, e.value.toString()]),
                ]),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['training_results'] == true) ...[
                _pdfSectionTitle('Training Results & Metrics'),
                _pdfTable(metrics.entries.map((e) => [e.key, e.value]).toList()),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['xai_explanations'] == true) ...[
                _pdfSectionTitle('XAI Explanations'),
                pw.Text(_buildXaiInsights(lang, activeModel),
                    style: const pw.TextStyle(fontSize: 12, lineSpacing: 4)),
                pw.SizedBox(height: 12),

                // ── SAGE ─────────────────────────────────────────
                if (xaiSage.isNotEmpty) ...[
                  pw.Text('SAGE — Global Feature Importance',
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.teal700)),
                  pw.SizedBox(height: 6),
                  ...xaiSage.take(8).map((item) {
                    final name = item['feature']?.toString() ?? '?';
                    final val = (item['importance'] as num?)?.toDouble() ?? 0;
                    final maxS = (xaiSage.first['importance'] as num?)?.toDouble() ?? 1.0;
                    final ratio = maxS > 0 ? (val / maxS).clamp(0.0, 1.0) : 0.0;
                    return pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 2),
                      child: pw.Row(children: [
                        pw.SizedBox(width: 110, child: pw.Text(name, style: const pw.TextStyle(fontSize: 10))),
                        pw.SizedBox(width: 6),
                        pw.Expanded(child: pw.Stack(children: [
                          pw.Container(height: 10, decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(3))),
                          pw.Container(height: 10, width: ratio * 200, decoration: pw.BoxDecoration(color: PdfColors.teal, borderRadius: pw.BorderRadius.circular(3))),
                        ])),
                        pw.SizedBox(width: 6),
                        pw.Text(val.toStringAsFixed(3), style: const pw.TextStyle(fontSize: 10)),
                      ]),
                    );
                  }),
                  pw.SizedBox(height: 12),
                ],

                // ── PFI ──────────────────────────────────────────
                if (xaiPfi.isNotEmpty) ...[
                  pw.Text('PFI — Permutation Feature Importance',
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo)),
                  pw.SizedBox(height: 6),
                  ...xaiPfi.take(8).map((item) {
                    final name = item['feature']?.toString() ?? '?';
                    final val = (item['importance'] as num?)?.toDouble() ?? 0;
                    final maxP = (xaiPfi.first['importance'] as num?)?.toDouble() ?? 1.0;
                    final ratio = maxP > 0 ? (val / maxP).clamp(0.0, 1.0) : 0.0;
                    return pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 2),
                      child: pw.Row(children: [
                        pw.SizedBox(width: 110, child: pw.Text(name, style: const pw.TextStyle(fontSize: 10))),
                        pw.SizedBox(width: 6),
                        pw.Expanded(child: pw.Stack(children: [
                          pw.Container(height: 10, decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(3))),
                          pw.Container(height: 10, width: ratio * 200, decoration: pw.BoxDecoration(color: PdfColors.indigo, borderRadius: pw.BorderRadius.circular(3))),
                        ])),
                        pw.SizedBox(width: 6),
                        pw.Text(val.toStringAsFixed(3), style: const pw.TextStyle(fontSize: 10)),
                      ]),
                    );
                  }),
                  pw.SizedBox(height: 12),
                ],

                // ── Fallback: model feature importance ───────────
                if (xaiSage.isEmpty && xaiPfi.isEmpty && topFi.isNotEmpty) ...[
                  pw.Text('Model Feature Importance',
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                  pw.SizedBox(height: 6),
                  ...topFi.map((item) {
                    final name = item['feature']?.toString() ?? '?';
                    final val = (item['importance'] as num?)?.toDouble() ?? 0;
                    final ratio = maxFi > 0 ? (val / maxFi).clamp(0.0, 1.0) : 0.0;
                    return pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 2),
                      child: pw.Row(children: [
                        pw.SizedBox(width: 110, child: pw.Text(name, style: const pw.TextStyle(fontSize: 10))),
                        pw.SizedBox(width: 6),
                        pw.Expanded(child: pw.Stack(children: [
                          pw.Container(height: 10, decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(3))),
                          pw.Container(height: 10, width: ratio * 200, decoration: pw.BoxDecoration(color: PdfColors.blue700, borderRadius: pw.BorderRadius.circular(3))),
                        ])),
                        pw.SizedBox(width: 6),
                        pw.Text(val.toStringAsFixed(3), style: const pw.TextStyle(fontSize: 10)),
                      ]),
                    );
                  }),
                  pw.SizedBox(height: 12),
                ],

                // ── SHAP ─────────────────────────────────────────
                if (xaiShap.isNotEmpty) ...[
                  pw.Text('SHAP — Local Explanation',
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                  pw.SizedBox(height: 6),
                  _pdfTable([
                    ['Feature', 'Value', 'Impact', 'Direction'],
                    ...xaiShap.take(8).map((e) => [
                      e['feature']?.toString() ?? '?',
                      (e['value'] as num?)?.toStringAsFixed(3) ?? '—',
                      (e['impact'] as num?)?.toDouble().abs().toStringAsFixed(4) ?? '—',
                      e['positive'] == true ? '+ Positive' : '- Negative',
                    ]),
                  ]),
                  pw.SizedBox(height: 12),
                ],

                // ── LIME ─────────────────────────────────────────
                if (xaiLime.isNotEmpty) ...[
                  pw.Text('LIME — Local Explanation',
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                  pw.SizedBox(height: 6),
                  _pdfTable([
                    ['Feature', 'Value', 'Impact', 'Direction'],
                    ...xaiLime.take(8).map((e) => [
                      e['feature']?.toString() ?? '?',
                      (e['value'] as num?)?.toStringAsFixed(3) ?? '—',
                      (e['impact'] as num?)?.toDouble().abs().toStringAsFixed(4) ?? '—',
                      e['positive'] == true ? '+ Positive' : '- Negative',
                    ]),
                  ]),
                  pw.SizedBox(height: 12),
                ],

                // ── PDP ──────────────────────────────────────────
                if (xaiPdpGrid.isNotEmpty) ...[
                  pw.Text('PDP — Partial Dependence${xaiPdpFeature != null ? " ($xaiPdpFeature)" : ""}',
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                  pw.SizedBox(height: 6),
                  _pdfTable([
                    ['Feature Value', 'Model Output'],
                    ...List.generate(xaiPdpGrid.length.clamp(0, 10), (i) =>
                      [xaiPdpGrid[i].toStringAsFixed(3), xaiPdpValues[i].toStringAsFixed(4)]),
                  ]),
                  pw.SizedBox(height: 12),
                ],

                // ── No data message ───────────────────────────────
                if (!hasXai && topFi.isEmpty)
                  pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(color: PdfColors.orange50, borderRadius: pw.BorderRadius.circular(6)),
                    child: pw.Text(
                      'No XAI data found. Run SAGE, PFI, SHAP or LIME on the Explainability page first.',
                      style: const pw.TextStyle(fontSize: 11, color: PdfColors.orange),
                    ),
                  ),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['preprocessing_steps'] == true) ...[
                _pdfSectionTitle('Data Preprocessing Steps'),
                _pdfTable([
                  ['Missing Values', 'Handled via imputation or row removal'],
                  ['Feature Scaling', 'StandardScaler applied (features already scaled)'],
                  ['Encoding', 'Categorical variables encoded before training'],
                  ['Train/Test Split', '80% training / 20% testing'],
                ]),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['visualizations'] == true) ...[
                _pdfSectionTitle('Visualizations & Charts'),
                if (topFi.isNotEmpty) ...[
                  pw.Text('Feature Importance Chart', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 8),
                  ...topFi.map((item) {
                    final name = item['feature']?.toString() ?? '?';
                    final val = (item['importance'] as num?)?.toDouble() ?? 0;
                    final ratio = maxFi > 0 ? val / maxFi : 0.0;
                    return pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 3),
                      child: pw.Row(children: [
                        pw.SizedBox(width: 120, child: pw.Text(name, style: const pw.TextStyle(fontSize: 11))),
                        pw.SizedBox(width: 8),
                        pw.Expanded(child: pw.Stack(children: [
                          pw.Container(height: 12, decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(4))),
                          pw.Container(height: 12, width: ratio.clamp(0.0, 1.0) * 200, decoration: pw.BoxDecoration(color: PdfColors.blue700, borderRadius: pw.BorderRadius.circular(4))),
                        ])),
                        pw.SizedBox(width: 8),
                        pw.Text(val.toStringAsFixed(3), style: const pw.TextStyle(fontSize: 11)),
                      ]),
                    );
                  }),
                  pw.SizedBox(height: 12),
                ],
                pw.Text('Metrics Summary', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 8),
                _pdfTable(metrics.entries.map((e) => [e.key, e.value]).toList()),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['geographic_map'] == true) ...[
                _pdfSectionTitle('Geographic Distribution Map'),
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(color: PdfColors.blue50, borderRadius: pw.BorderRadius.circular(8)),
                  child: pw.Text(
                    'Geographic visualization is available in the Geospatial Map module of OceanXplain. Navigate to that page to view and export the map.',
                    style: const pw.TextStyle(fontSize: 12, color: PdfColors.blue800),
                  ),
                ),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['conclusions'] == true) ...[
                _pdfSectionTitle('Conclusions & Recommendations'),
                pw.Text(
                  'The $modelName model demonstrated ${isRegression ? 'strong predictive performance on the regression task' : 'reliable classification performance'}. '
                  'Further tuning of hyperparameters or additional feature engineering may improve results. '
                  'Review the XAI section for actionable insights on feature contributions.',
                  style: const pw.TextStyle(fontSize: 12, lineSpacing: 4),
                ),
                pw.SizedBox(height: 20),
              ],

              if (_sectionState['appendix'] == true && topFi.isNotEmpty) ...[
                _pdfSectionTitle('Appendix — Raw Data Tables'),
                pw.Text('Full Feature Importance Table', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 8),
                _pdfTable([
                  ['Feature', 'Importance Score'],
                  ...topFi.map((e) => [
                    e['feature']?.toString() ?? '?',
                    (e['importance'] as num?)?.toDouble().toStringAsFixed(6) ?? '—',
                  ]),
                ]),
              ],
            ],
          ),
        );

        final bytes = await doc.save();
        final fileName = 'OceanXplain_Report_${DateTime.now().millisecondsSinceEpoch}.pdf';
        await FileSaver.instance.saveFile(
          name: fileName,
          bytes: Uint8List.fromList(bytes),
          mimeType: MimeType.pdf,
        );
      }

      pw.Widget _pdfSectionTitle(String title) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
          pw.Divider(color: PdfColors.blue200, thickness: 1),
          pw.SizedBox(height: 8),
        ],
      );

      pw.Widget _pdfTable(List<List<String>> rows) => pw.Table(
        columnWidths: {0: const pw.FlexColumnWidth(2), 1: const pw.FlexColumnWidth(3)},
        children: rows.map((row) => pw.TableRow(
          decoration: pw.BoxDecoration(color: rows.indexOf(row).isEven ? PdfColors.grey50 : PdfColors.white),
          children: row.map((cell) => pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: pw.Text(cell, style: const pw.TextStyle(fontSize: 12)),
          )).toList(),
        )).toList(),
      );
  //methode file picker 
   Future<void> _exportHtml(dynamic activeModel, dynamic dataset, dynamic auth, LanguageProvider lang) async {
      final title = lang.t('OceanXplain Analysis Report', "Rapport d'analyse OceanXplain");
      final generatedAt = DateTime.now();
      final dateStr = '${generatedAt.day}/${generatedAt.month}/${generatedAt.year}';
      final author = activeModel?.ownerName ?? auth?.currentChercheur?.name ?? '—';
      final modelName = activeModel?.name ?? '—';
      final datasetName = dataset?.name ?? activeModel?.datasetName ?? '—';
      final taskType = activeModel?.taskType ?? '—';
      final isRegression = taskType == 'regression';

      // ── Metrics section ───────────────────────────────────────────
      String metricsRows = '';
      if (activeModel != null) {
        if (isRegression) {
          metricsRows = '''
            <tr><td>R²</td><td>${activeModel.r2?.toStringAsFixed(4) ?? '—'}</td></tr>
            <tr><td>MAE</td><td>${activeModel.mae?.toStringAsFixed(4) ?? '—'}</td></tr>
            <tr><td>MSE</td><td>${activeModel.mse?.toStringAsFixed(4) ?? '—'}</td></tr>
            <tr><td>RMSE</td><td>${activeModel.rmse?.toStringAsFixed(4) ?? '—'}</td></tr>
          ''';
        } else {
          metricsRows = '''
            <tr><td>Accuracy</td><td>${activeModel.bestAccuracy != null ? '${(activeModel.bestAccuracy! * 100).toStringAsFixed(1)}%' : '—'}</td></tr>
            <tr><td>Precision</td><td>${activeModel.precision != null ? '${(activeModel.precision! * 100).toStringAsFixed(1)}%' : '—'}</td></tr>
            <tr><td>Recall</td><td>${activeModel.recall != null ? '${(activeModel.recall! * 100).toStringAsFixed(1)}%' : '—'}</td></tr>
            <tr><td>F1-Score</td><td>${activeModel.f1Score?.toStringAsFixed(4) ?? '—'}</td></tr>
            <tr><td>AUC</td><td>${activeModel.auc?.toStringAsFixed(4) ?? '—'}</td></tr>
          ''';
        }
      }

      // ── Hyperparameters section ───────────────────────────────────
      String hyperRows = '';
      if (activeModel?.hyperparameters != null) {
        for (final e in (activeModel.hyperparameters as Map<String, dynamic>).entries) {
          hyperRows += '<tr><td>${e.key}</td><td>${e.value}</td></tr>';
        }
      }

      // ── Feature importance bars ───────────────────────────────────
      String fiBars = '';
      final fi = activeModel?.featureImportance as List<Map<String, dynamic>>?;
      if (fi != null && fi.isNotEmpty) {
        final sorted = [...fi]..sort((a, b) =>
            ((b['importance'] as num?)?.toDouble() ?? 0)
                .compareTo((a['importance'] as num?)?.toDouble() ?? 0));
        final top = sorted.take(8).toList();
        final maxVal = (top.first['importance'] as num?)?.toDouble() ?? 1.0;
        for (final item in top) {
          final name = item['feature'] ?? '?';
          final val = (item['importance'] as num?)?.toDouble() ?? 0;
          final pct = maxVal > 0 ? (val / maxVal * 100).toStringAsFixed(1) : '0';
          fiBars += '''
            <div class="fi-row">
              <span class="fi-label">$name</span>
              <div class="fi-bar-bg">
                <div class="fi-bar" style="width:$pct%"></div>
              </div>
              <span class="fi-val">${val.toStringAsFixed(3)}</span>
            </div>
          ''';
        }
      }

      // ── Dataset overview rows ─────────────────────────────────────
      String datasetRows = '''
        <tr><td>Dataset</td><td>$datasetName</td></tr>
        <tr><td>Samples</td><td>${dataset?.rowCount ?? '—'}</td></tr>
        <tr><td>Features</td><td>${dataset?.features?.length ?? activeModel?.featureImportance?.length ?? '—'}</td></tr>
        <tr><td>Task Type</td><td>${taskType[0].toUpperCase()}${taskType.substring(1)}</td></tr>
        <tr><td>Target Variable</td><td>${dataset?.targetVariable ?? '—'}</td></tr>
      ''';

      // ── Sections ─────────────────────────────────────────────────
      final sections = StringBuffer();

      if (_sectionState['executive_summary'] == true) {
        sections.write('''
          <div class="section">
            <h2>Executive Summary</h2>
            <p>${_buildExecutiveSummary(lang, activeModel, dataset)}</p>
          </div>
        ''');
      }

      if (_sectionState['dataset_overview'] == true) {
        sections.write('''
          <div class="section">
            <h2>Dataset Overview</h2>
            <table><tbody>$datasetRows</tbody></table>
          </div>
        ''');
      }

      if (_sectionState['model_architecture'] == true && activeModel != null) {
        sections.write('''
          <div class="section">
            <h2>Model Architecture &amp; Hyperparameters</h2>
            <table>
              <tbody>
                <tr><td>Algorithm</td><td>${activeModel.modelType ?? '—'}</td></tr>
                $hyperRows
              </tbody>
            </table>
          </div>
        ''');
      }

      if (_sectionState['training_results'] == true) {
        sections.write('''
          <div class="section">
            <h2>Training Results &amp; Metrics</h2>
            <table><tbody>$metricsRows</tbody></table>
          </div>
        ''');
      }

      if (_sectionState['xai_explanations'] == true) {
        final xaiProv = Provider.of<DatasetProviderUML>(context, listen: false);
        final sageSvg = _buildXaiSvgBars(xaiProv.xaiSage, '#0d9488');
        final pfiSvg  = _buildXaiSvgBars(xaiProv.xaiPfi,  '#4f46e5');
        final fallbackSvg = (xaiProv.xaiSage.isEmpty && xaiProv.xaiPfi.isEmpty) ? fiBars : '';

        final shapRows = xaiProv.xaiShap.take(8).map((e) {
          final isPos = e['positive'] == true;
          final color = isPos ? '#059669' : '#dc2626';
          final arrow = isPos ? '&#9650;' : '&#9660;';
          final impact = (e['impact'] as num?)?.toDouble().abs().toStringAsFixed(4) ?? '—';
          return '<tr><td>${e['feature'] ?? '?'}</td>'
                 '<td>${(e['value'] as num?)?.toStringAsFixed(3) ?? '—'}</td>'
                 '<td>$impact</td>'
                 '<td style="color:$color">$arrow ${isPos ? 'Positive' : 'Negative'}</td></tr>';
        }).join();

        final limeRows = xaiProv.xaiLime.take(8).map((e) {
          final isPos = e['positive'] == true;
          final color = isPos ? '#059669' : '#dc2626';
          final arrow = isPos ? '&#9650;' : '&#9660;';
          final impact = (e['impact'] as num?)?.toDouble().abs().toStringAsFixed(4) ?? '—';
          return '<tr><td>${e['feature'] ?? '?'}</td>'
                 '<td>${(e['value'] as num?)?.toStringAsFixed(3) ?? '—'}</td>'
                 '<td>$impact</td>'
                 '<td style="color:$color">$arrow ${isPos ? 'Positive' : 'Negative'}</td></tr>';
        }).join();

        final pdpRows = List.generate(
          xaiProv.xaiPdpGrid.length.clamp(0, 10),
          (i) => '<tr><td>${xaiProv.xaiPdpGrid[i].toStringAsFixed(3)}</td>'
                 '<td>${xaiProv.xaiPdpValues[i].toStringAsFixed(4)}</td></tr>',
        ).join();

        final pdpFeature = xaiProv.xaiPdpFeature ?? '';
        final noData = !xaiProv.hasXaiData && fiBars.isEmpty;

        sections.write('''
          <div class="section">
            <h2>XAI Explanations</h2>
            <p>${_buildXaiInsights(lang, activeModel)}</p>

            ${sageSvg.isNotEmpty ? '<h3 class="subsection">SAGE &mdash; Global Feature Importance</h3>$sageSvg' : ''}
            ${pfiSvg.isNotEmpty  ? '<h3 class="subsection">PFI &mdash; Permutation Feature Importance</h3>$pfiSvg'  : ''}
            ${fallbackSvg.isNotEmpty ? '<h3 class="subsection">Model Feature Importance</h3><div class="fi-container">$fallbackSvg</div>' : ''}

            ${shapRows.isNotEmpty ? '''
              <h3 class="subsection">SHAP &mdash; Local Explanation</h3>
              <table>
                <thead><tr style="background:#e8f0fe"><td>Feature</td><td>Value</td><td>Impact</td><td>Direction</td></tr></thead>
                <tbody>$shapRows</tbody>
              </table>
            ''' : ''}

            ${limeRows.isNotEmpty ? '''
              <h3 class="subsection">LIME &mdash; Local Explanation</h3>
              <table>
                <thead><tr style="background:#ede9fe"><td>Feature</td><td>Value</td><td>Impact</td><td>Direction</td></tr></thead>
                <tbody>$limeRows</tbody>
              </table>
            ''' : ''}

            ${pdpRows.isNotEmpty ? '''
              <h3 class="subsection">PDP &mdash; Partial Dependence${pdpFeature.isNotEmpty ? ' ($pdpFeature)' : ''}</h3>
              <table>
                <thead><tr style="background:#ecfdf5"><td>Feature Value</td><td>Model Output</td></tr></thead>
                <tbody>$pdpRows</tbody>
              </table>
            ''' : ''}

            ${noData ? '<p style="color:#9ca3af;font-style:italic">No XAI data found. Run analyses on the Explainability page first.</p>' : ''}
          </div>
        ''');
      }

      if (_sectionState['preprocessing_steps'] == true) {
        sections.write('''
          <div class="section">
            <h2>Data Preprocessing Steps</h2>
            <table><tbody>
              <tr><td>Missing Values</td><td>Handled via imputation or row removal</td></tr>
              <tr><td>Feature Scaling</td><td>StandardScaler applied (features already scaled)</td></tr>
              <tr><td>Encoding</td><td>Categorical variables encoded before training</td></tr>
              <tr><td>Train/Test Split</td><td>80% training / 20% testing</td></tr>
              ${activeModel != null && (activeModel.featureImportance?.isNotEmpty ?? false) ? '<tr><td>Selected Features</td><td>${(activeModel.featureImportance as List).map((e) => e["feature"]).join(", ")}</td></tr>' : ''}
            </tbody></table>
          </div>
        ''');
      }

      if (_sectionState['visualizations'] == true) {
        // Build inline SVG bar chart of feature importance
        String svgChart = '';
        final fiViz = activeModel?.featureImportance as List<Map<String, dynamic>>?;
        if (fiViz != null && fiViz.isNotEmpty) {
          final sorted = [...fiViz]..sort((a, b) =>
              ((b['importance'] as num?)?.toDouble() ?? 0)
                  .compareTo((a['importance'] as num?)?.toDouble() ?? 0));
          final top = sorted.take(6).toList();
          final maxV = (top.first['importance'] as num?)?.toDouble() ?? 1.0;
          final barHeight = 28;
          final gap = 10;
          final svgHeight = top.length * (barHeight + gap) + 40;
          final bars = top.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            final name = item['feature']?.toString() ?? '?';
            final val = (item['importance'] as num?)?.toDouble() ?? 0;
            final barW = maxV > 0 ? (val / maxV * 340).toStringAsFixed(1) : '0';
            final y = 20 + i * (barHeight + gap);
            return '''
              <text x="0" y="${y + 18}" font-size="11" fill="#374151">$name</text>
              <rect x="140" y="$y" width="$barW" height="$barHeight" rx="4" fill="#1a4fa0" opacity="0.8"/>
              <text x="${140 + double.parse(barW) + 6}" y="${y + 18}" font-size="11" fill="#6b7280">${val.toStringAsFixed(3)}</text>
            ''';
          }).join();
          svgChart = '''
            <svg width="520" height="$svgHeight" xmlns="http://www.w3.org/2000/svg">
              <text x="0" y="14" font-size="12" font-weight="bold" fill="#1a4fa0">Feature Importance</text>
              $bars
            </svg>
          ''';
        }

        sections.write('''
          <div class="section">
            <h2>Visualizations &amp; Charts</h2>
            ${svgChart.isNotEmpty ? svgChart : '<p>No feature importance data available for visualization.</p>'}
            ${activeModel != null ? '''
            <div style="margin-top:24px">
              <h3 style="font-size:14px;font-weight:600;color:#1a4fa0;margin-bottom:12px">Metrics Summary</h3>
              <div style="display:flex;gap:12px;flex-wrap:wrap">
                ${isRegression ? '''
                  <div style="background:#e8f0fe;border-radius:8px;padding:12px 20px;text-align:center"><div style="font-size:20px;font-weight:700;color:#1a4fa0">${activeModel.r2?.toStringAsFixed(3) ?? '—'}</div><div style="font-size:11px;color:#6b7280">R²</div></div>
                  <div style="background:#e0f7fa;border-radius:8px;padding:12px 20px;text-align:center"><div style="font-size:20px;font-weight:700;color:#0891b2">${activeModel.mae?.toStringAsFixed(3) ?? '—'}</div><div style="font-size:11px;color:#6b7280">MAE</div></div>
                  <div style="background:#e8f5e9;border-radius:8px;padding:12px 20px;text-align:center"><div style="font-size:20px;font-weight:700;color:#059669">${activeModel.rmse?.toStringAsFixed(3) ?? '—'}</div><div style="font-size:11px;color:#6b7280">RMSE</div></div>
                ''' : '''
                  <div style="background:#e8f0fe;border-radius:8px;padding:12px 20px;text-align:center"><div style="font-size:20px;font-weight:700;color:#1a4fa0">${activeModel.bestAccuracy != null ? (activeModel.bestAccuracy! * 100).toStringAsFixed(1) + '%' : '—'}</div><div style="font-size:11px;color:#6b7280">Accuracy</div></div>
                  <div style="background:#e0f7fa;border-radius:8px;padding:12px 20px;text-align:center"><div style="font-size:20px;font-weight:700;color:#0891b2">${activeModel.f1Score?.toStringAsFixed(3) ?? '—'}</div><div style="font-size:11px;color:#6b7280">F1-Score</div></div>
                  <div style="background:#e8f5e9;border-radius:8px;padding:12px 20px;text-align:center"><div style="font-size:20px;font-weight:700;color:#059669">${activeModel.auc?.toStringAsFixed(3) ?? '—'}</div><div style="font-size:11px;color:#6b7280">AUC</div></div>
                '''}
              </div>
            </div>
            ''' : ''}
          </div>
        ''');
      }

      if (_sectionState['geographic_map'] == true) {
        sections.write('''
          <div class="section">
            <h2>Geographic Distribution Map</h2>
            <p>Geographic visualization is available in the Geospatial Map module of the OceanXplain platform. 
            Export the map directly from that page for inclusion in your final report.</p>
            <div style="margin-top:16px;background:#f0f7ff;border:1px solid #bfdbfe;border-radius:8px;padding:16px;font-size:13px;color:#1e40af">
              💡 Tip: Navigate to <strong>Geospatial Map</strong> in the sidebar to view and export the geographic distribution of your dataset.
            </div>
          </div>
        ''');
      }

      if (_sectionState['conclusions'] == true) {
        sections.write('''
          <div class="section">
            <h2>Conclusions &amp; Recommendations</h2>
            <p>
              The $modelName model demonstrated ${isRegression ? 'strong predictive performance on the regression task' : 'reliable classification performance'}.
              Further tuning of hyperparameters or additional feature engineering may improve results.
              Review the XAI section for actionable insights on feature contributions.
            </p>
          </div>
        ''');
      }

      if (_sectionState['appendix'] == true) {
        String appendixRows = '';
        final fiApp = activeModel?.featureImportance as List<Map<String, dynamic>>?;
        if (fiApp != null && fiApp.isNotEmpty) {
          appendixRows = fiApp.map((e) =>
            '<tr><td>${e['feature'] ?? '?'}</td><td>${(e['importance'] as num?)?.toDouble().toStringAsFixed(6) ?? '—'}</td></tr>'
          ).join();
        }
        sections.write('''
          <div class="section">
            <h2>Appendix — Raw Data Tables</h2>
            <h3 style="font-size:14px;font-weight:600;margin-bottom:8px;color:#374151">Full Feature Importance Table</h3>
            ${appendixRows.isNotEmpty ? '''
              <table>
                <thead><tr style="background:#e8f0fe"><td style="font-weight:700">Feature</td><td style="font-weight:700">Importance Score</td></tr></thead>
                <tbody>$appendixRows</tbody>
              </table>
            ''' : '<p>No feature importance data available.</p>'}
            <div style="margin-top:24px">
              <h3 style="font-size:14px;font-weight:600;margin-bottom:8px;color:#374151">Model Configuration</h3>
              <table><tbody>
                <tr><td>Model ID</td><td>${activeModel?.id ?? '—'}</td></tr>
                <tr><td>Created At</td><td>${activeModel?.createdAt?.toIso8601String() ?? '—'}</td></tr>
                <tr><td>Owner</td><td>${activeModel?.ownerName ?? '—'}</td></tr>
                <tr><td>Public</td><td>${activeModel?.isPublic == true ? 'Yes' : 'No'}</td></tr>
              </tbody></table>
            </div>
          </div>
        ''');
      }

      // ── Full HTML document ────────────────────────────────────────
      final htmlOutput = '''<!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8"/>
      <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
      <title>$title</title>
      <style>
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body { font-family: 'Segoe UI', Arial, sans-serif; background: #f4f7fb; color: #1a2233; }
        .page { max-width: 900px; margin: 40px auto; background: #fff; border-radius: 12px; box-shadow: 0 4px 24px rgba(0,0,0,0.08); overflow: hidden; }
        .header { background: linear-gradient(135deg, #1a4fa0 0%, #0ea5e9 100%); color: #fff; padding: 40px 48px 32px; }
        .header h1 { font-size: 28px; font-weight: 700; margin-bottom: 6px; }
        .header .subtitle { font-size: 16px; opacity: 0.85; margin-bottom: 4px; }
        .header .meta { font-size: 13px; opacity: 0.7; margin-top: 16px; }
        .header .meta span { margin-right: 24px; }
        .body { padding: 40px 48px; }
        .section { margin-bottom: 36px; }
        .section h2 { font-size: 18px; font-weight: 700; color: #1a4fa0; border-bottom: 2px solid #e2eaf6; padding-bottom: 8px; margin-bottom: 16px; }
        .section p { font-size: 14px; line-height: 1.7; color: #374151; }
        table { width: 100%; border-collapse: collapse; font-size: 14px; }
        td { padding: 10px 14px; border-bottom: 1px solid #f0f4fa; }
        tr td:first-child { font-weight: 600; color: #1a4fa0; width: 40%; }
        tr:last-child td { border-bottom: none; }
        .fi-container { margin-top: 16px; }
        .fi-row { display: flex; align-items: center; margin-bottom: 8px; gap: 10px; }
        .fi-label { width: 140px; font-size: 12px; font-weight: 500; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
        .fi-bar-bg { flex: 1; background: #e2eaf6; border-radius: 4px; height: 14px; overflow: hidden; }
        .fi-bar { height: 100%; background: #1a4fa0; border-radius: 4px; }
        .fi-val { width: 44px; font-size: 12px; color: #6b7280; text-align: right; }
        .footer { text-align: center; font-size: 12px; color: #9ca3af; padding: 24px 48px; border-top: 1px solid #f0f4fa; }
      </style>
    </head>
    <body>
      <div class="page">
        <div class="header">
          <div class="subtitle">🌊 OceanXplain — Marine AI Platform</div>
          <h1>$title</h1>
          <div class="subtitle">$modelName &nbsp;·&nbsp; $datasetName</div>
          <div class="meta">
            <span>📅 $dateStr</span>
            <span>👤 $author</span>
            <span>🧠 ${taskType[0].toUpperCase()}${taskType.substring(1)}</span>
          </div>
        </div>
        <div class="body">
          ${sections.toString()}
        </div>
        <div class="footer">
          Generated by OceanXplain · $dateStr
        </div>
      </div>
    </body>
    </html>''';
      final bytes = Uint8List.fromList(utf8.encode(htmlOutput));
      await FileSaver.instance.saveFile(
        name: 'OceanXplain_Report_${DateTime.now().millisecondsSinceEpoch}.html',
        bytes: bytes,
        mimeType: MimeType.text,
      );
    }

  String selectedFormat = 'PDF';
  String selectedPaperSize = 'A4';
  bool includeCode = false;
  bool _isExporting = false;

  static const List<_SectionDef> _sectionDefs = [
    _SectionDef('executive_summary', true),
    _SectionDef('dataset_overview', true),
    _SectionDef('preprocessing_steps', true),
    _SectionDef('model_architecture', true),
    _SectionDef('training_results', true),
    _SectionDef('xai_explanations', true),
    _SectionDef('visualizations', true),
    _SectionDef('geographic_map', true),
    _SectionDef('conclusions', true),
    _SectionDef('appendix', false),
  ];

  final Map<String, bool> _sectionState = {
    for (final s in _sectionDefs) s.key: s.defaultOn,
  };

  String _sectionLabel(String key, LanguageProvider lang) {
    const labels = {
      'executive_summary': ('Executive Summary', 'Résumé exécutif'),
      'dataset_overview': ("Dataset Overview", "Vue d'ensemble du jeu de données"),
      'preprocessing_steps': ('Data Preprocessing Steps', 'Étapes de prétraitement'),
      'model_architecture': ('Model Architecture & Hyperparameters', 'Architecture et hyperparamètres'),
      'training_results': ("Training Results & Metrics", "Résultats et métriques d'entraînement"),
      'xai_explanations': ('XAI Explanations', 'Explications XAI'),
      'visualizations': ('Visualizations & Charts', 'Visualisations et graphiques'),
      'geographic_map': ('Geographic Distribution Map', 'Carte de distribution géographique'),
      'conclusions': ('Conclusions & Recommendations', 'Conclusions et recommandations'),
      'appendix': ('Appendix (Raw Data Tables)', 'Annexe (tableaux de données brutes)'),
    };
    final pair = labels[key];
    if (pair == null) return key;
    return lang.t(pair.$1, pair.$2);
  }



  // ── Step 5: Dynamic executive summary ────────────────────────
  String _buildExecutiveSummary(LanguageProvider lang, dynamic activeModel, dynamic dataset) {
    if (activeModel == null) {
      return lang.t(
        'No model has been selected. Please train or select a model to generate a full report.',
        "Aucun modèle sélectionné. Veuillez entraîner ou sélectionner un modèle pour générer un rapport complet.",
      );
    }
    final modelName = activeModel.name ?? lang.t('Unknown model', 'Modèle inconnu');
    final datasetName = dataset?.name ?? activeModel.datasetName ?? lang.t('unknown dataset', 'jeu de données inconnu');
    final rowCount = dataset?.rowCount ?? 0;
    final featureCount = (dataset?.features?.length ?? activeModel.featureImportance?.length ?? 0) as int;
    final taskType = activeModel.taskType ?? 'classification';
    final isRegression = taskType == 'regression';

    String metricSummary;
    if (isRegression) {
      final r2 = activeModel.r2 != null ? activeModel.r2!.toStringAsFixed(3) : '—';
      final mae = activeModel.mae != null ? activeModel.mae!.toStringAsFixed(3) : '—';
      metricSummary = lang.t('The model achieved an R² of $r2 and a MAE of $mae.', "Le modèle a atteint un R² de $r2 et un MAE de $mae.");
    } else {
      final acc = activeModel.bestAccuracy != null ? '${(activeModel.bestAccuracy! * 100).toStringAsFixed(1)}%' : '—';
      final f1 = activeModel.f1Score != null ? activeModel.f1Score!.toStringAsFixed(3) : '—';
      metricSummary = lang.t('The model achieved an accuracy of $acc and an F1-Score of $f1.', "Le modèle a atteint une précision de $acc et un F1-Score de $f1.");
    }

    final sampleText = rowCount > 0 ? lang.t('$rowCount samples', '$rowCount échantillons') : lang.t('an unknown number of samples', "un nombre inconnu d'échantillons");
    final featureText = featureCount > 0 ? lang.t('$featureCount features', '$featureCount variables') : lang.t('multiple features', 'plusieurs variables');

    return lang.t(
      'This report presents a $taskType analysis of the "$datasetName" dataset using the $modelName model. The study analyzed $sampleText across $featureText. $metricSummary',
      'Ce rapport présente une analyse de $taskType du jeu de données "$datasetName" en utilisant le modèle $modelName. L\'étude a analysé $sampleText sur $featureText. $metricSummary',
    );
  }

  // ── Step 4: XAI insights from real feature importance ─────────
  String _buildXaiInsights(LanguageProvider lang, dynamic activeModel) {
    if (activeModel == null) {
      return lang.t(
        'No model selected. XAI insights will appear after model selection.',
        "Aucun modèle sélectionné. Les insights XAI apparaîtront après la sélection d'un modèle.",
      );
    }
    final fi = activeModel.featureImportance;
    if (fi == null || fi.isEmpty) {
      return lang.t('No feature importance data available for this model.', "Aucune donnée d'importance des variables disponible pour ce modèle.");
    }
    final sorted = [...fi]..sort((a, b) {
        final av = (a['importance'] as num?)?.toDouble() ?? 0;
        final bv = (b['importance'] as num?)?.toDouble() ?? 0;
        return bv.compareTo(av);
      });
    final top = sorted.take(3).toList();
    final parts = top.map((e) {
      final name = e['feature'] ?? '?';
      final val = ((e['importance'] as num?)?.toDouble() ?? 0).toStringAsFixed(2);
      return '$name ($val)';
    }).join(', ');
    return lang.t(
      'Feature importance analysis reveals that the top predictors are: $parts.',
      "L'analyse de l'importance des variables révèle que les meilleurs prédicteurs sont : $parts.",
    );
  }

  // ── Step 6: Build full report data map ────────────────────────

  // ── Step 6: Main export button ────────────────────────────────
  Future<void> _exportReport(dynamic activeModel, dynamic dataset, dynamic auth, LanguageProvider lang) async {
  if (activeModel == null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(lang.t('Please select a model before exporting.', "Veuillez sélectionner un modèle avant d'exporter.")),
      backgroundColor: Colors.orange,
    ));
    return;
  }
  if (!mounted) return;
  setState(() => _isExporting = true);
  try {
    if (selectedFormat == 'PDF') {
      await _exportPdf(activeModel, dataset, auth, lang);
    } else if (selectedFormat == 'Word') {
      await _exportWord(activeModel, dataset, auth, lang);
    } else {
      await _exportHtml(activeModel, dataset, auth, lang);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('Report exported successfully.', 'Rapport exporté avec succès.')),
        backgroundColor: AppTheme.accentTeal,
      ));
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('Export failed: $e', "Échec de l'export : $e")),
        backgroundColor: Colors.red,
      ));
    }
  } finally {
    if (mounted) setState(() => _isExporting = false);
  }
}

  // ── Step 7: Quick export — model info ─────────────────────────
  Future<void> _exportModelInfo(dynamic activeModel, LanguageProvider lang) async {
    if (activeModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('No model selected.', 'Aucun modèle sélectionné.')),
        backgroundColor: Colors.orange,
      ));
      return;
    }
    final data = {
      'model_id': activeModel.id,
      'model_name': activeModel.name,
      'model_type': activeModel.modelType,
      'task_type': activeModel.taskType,
      'hyperparameters': activeModel.hyperparameters,
      'feature_importance': activeModel.featureImportance,
      'is_public': activeModel.isPublic,
      'created_at': activeModel.createdAt?.toIso8601String(),
    };
    await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('Model info copied to clipboard.', 'Infos du modèle copiées.')),
        backgroundColor: AppTheme.primaryBlue,
      ));
    }
  }

  // ── Step 7: Quick export — results CSV ───────────────────────
  Future<void> _exportResults(dynamic activeModel, LanguageProvider lang) async {
    if (activeModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('No model selected.', 'Aucun modèle sélectionné.')),
        backgroundColor: Colors.orange,
      ));
      return;
    }
    final isRegression = activeModel.taskType == 'regression';
    final metrics = isRegression
        ? {'r2': activeModel.r2, 'mae': activeModel.mae, 'mse': activeModel.mse, 'rmse': activeModel.rmse}
        : {'accuracy': activeModel.bestAccuracy, 'balanced_accuracy': activeModel.balancedAccuracy, 'precision': activeModel.precision, 'recall': activeModel.recall, 'f1_score': activeModel.f1Score, 'f1_weighted': activeModel.f1ScoreWeighted, 'auc': activeModel.auc};
    final csv = 'metric,value\n${metrics.entries.map((e) => '${e.key},${e.value ?? ""}').join('\n')}';
    await Clipboard.setData(ClipboardData(text: csv));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('Results CSV copied to clipboard.', 'CSV des résultats copié.')),
        backgroundColor: AppTheme.secondaryCyan,
      ));
    }
  }

  // ── Step 7: Quick export — XAI CSV ───────────────────────────
  Future<void> _exportXai(dynamic activeModel, LanguageProvider lang) async {
    if (activeModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('No model selected.', 'Aucun modèle sélectionné.')),
        backgroundColor: Colors.orange,
      ));
      return;
    }
    final fi = activeModel.featureImportance as List<Map<String, dynamic>>?;
    if (fi == null || fi.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('No XAI data available for this model.', 'Aucune donnée XAI disponible.')),
        backgroundColor: Colors.orange,
      ));
      return;
    }
    final csv = 'feature,importance\n${fi.map((e) => '${e['feature']},${e['importance']}').join('\n')}';
    await Clipboard.setData(ClipboardData(text: csv));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('XAI feature importance CSV copied to clipboard.', 'CSV XAI copié.')),
        backgroundColor: AppTheme.chartColors[4],
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final datasetProvider = Provider.of<DatasetProviderUML>(context);
    final auth = Provider.of<AuthProvider>(context);
    final activeModel = datasetProvider.activeModel;
    final dataset = datasetProvider.datasetForActiveModel;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Page header
          Text(lang.exportReports, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.foregroundText)),
          const SizedBox(height: 8),
          Text(lang.exportReportsSub, style: TextStyle(fontSize: 16, color: AppTheme.mutedForeground)),

          // No model warning banner
          if (activeModel == null && !datasetProvider.isLoadingDatasets) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.orange, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      lang.t(
                        'No active model selected. Go to Model Training to train or select a model.',
                        "Aucun modèle actif sélectionné. Allez dans Entraînement pour entraîner ou sélectionner un modèle.",
                      ),
                      style: const TextStyle(fontSize: 13, color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 32),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Left: Report Preview ──────────────────────────
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lang.reportPreview, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            // ── Step 2: Real report header ──────
                            Center(
                              child: Column(
                                children: [
                                  Icon(Icons.waves, size: 40, color: AppTheme.primaryBlue),
                                  const SizedBox(height: 8),
                                  Text(
                                    lang.t('OceanXplain Analysis Report', "Rapport d'analyse OceanXplain"),
                                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.foregroundText),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    activeModel?.name ?? lang.t('No model selected', 'Aucun modèle sélectionné'),
                                    style: TextStyle(fontSize: 16, color: AppTheme.mutedForeground),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dataset?.name ?? activeModel?.datasetName ?? lang.t('Unknown dataset', 'Jeu de données inconnu'),
                                    style: TextStyle(fontSize: 14, color: AppTheme.mutedForeground),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text(
                                        activeModel?.createdAt != null
                                            ? '${activeModel!.createdAt!.day}/${activeModel.createdAt!.month}/${activeModel.createdAt!.year}'
                                            : '—',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                      const SizedBox(width: 20),
                                      Icon(Icons.person, size: 14, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text(
                                        activeModel?.ownerName ?? auth.currentChercheur?.name ?? '—',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),

                            // ── Step 5: Dynamic executive summary
                            if (_sectionState['executive_summary'] == true) ...[
                              Text(lang.t('Executive Summary', 'Résumé exécutif'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Text(_buildExecutiveSummary(lang, activeModel, dataset), style: const TextStyle(fontSize: 12, height: 1.5)),
                              const SizedBox(height: 24),
                            ],

                            // ── Step 3: Real dataset overview ───
                            if (_sectionState['dataset_overview'] == true) ...[
                              Text(lang.t("Dataset Overview", "Vue d'ensemble du jeu de données"), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              _buildReportInfoRow(lang.t('Dataset', 'Jeu de données'), dataset?.name ?? activeModel?.datasetName ?? '—'),
                              _buildReportInfoRow(
                                lang.t('Samples', 'Échantillons'),
                                (dataset != null && dataset.rowCount > 0)
                                  ? dataset.rowCount.toString()
                                    : '—',
                              ),
                              _buildReportInfoRow(
                                lang.t('Features', 'Variables'),
                                () {
                                  final fromDataset = dataset != null ? (dataset.features.length) : 0;
                                  final fromModel = activeModel != null ? (activeModel.featureImportance?.length ?? 0) : 0;
                                  final count = fromDataset > 0 ? fromDataset : fromModel;
                                  return count > 0 ? count.toString() : '—';
                                }(),
                              ),
                              
                              _buildReportInfoRow(
                                lang.t('Task Type', 'Type de tâche'),
                                activeModel?.taskType != null
                                    ? activeModel!.taskType!.substring(0, 1).toUpperCase() + activeModel.taskType!.substring(1)
                                    : '—',
                              ),
                              if (dataset != null && (dataset.targetVariable).isNotEmpty)
                                _buildReportInfoRow(lang.t('Target Variable', 'Variable cible'), dataset.targetVariable),
                              const SizedBox(height: 24),
                            ],

                            // ── Step 3: Model architecture ───────
                            if (_sectionState['model_architecture'] == true && activeModel != null) ...[
                              Text(lang.t('Model Architecture & Hyperparameters', 'Architecture et hyperparamètres'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              _buildReportInfoRow(lang.t('Algorithm', 'Algorithme'), activeModel.modelType ?? '—'),
                              if (activeModel.hyperparameters != null && activeModel.hyperparameters!.isNotEmpty)
                                ...activeModel.hyperparameters!.entries.map((e) => _buildReportInfoRow(e.key, e.value.toString())),
                              const SizedBox(height: 24),
                            ],

                            // ── Step 2: Real metrics ─────────────
                            if (_sectionState['training_results'] == true) ...[
                              Text(lang.t('Model Performance', 'Performance du modèle'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              activeModel == null
                                  ? Text(lang.t('No model selected yet.', 'Aucun modèle sélectionné.'), style: TextStyle(color: AppTheme.mutedForeground))
                                  : activeModel.taskType == 'regression'
                                      ? Row(children: [
                                          Expanded(child: _buildReportMetric('R²', activeModel.r2 != null ? activeModel.r2!.toStringAsFixed(3) : '—', AppTheme.primaryBlue)),
                                          Expanded(child: _buildReportMetric('MAE', activeModel.mae != null ? activeModel.mae!.toStringAsFixed(3) : '—', AppTheme.secondaryCyan)),
                                          Expanded(child: _buildReportMetric('RMSE', activeModel.rmse != null ? activeModel.rmse!.toStringAsFixed(3) : '—', AppTheme.accentTeal)),
                                          Expanded(child: _buildReportMetric('MSE', activeModel.mse != null ? activeModel.mse!.toStringAsFixed(3) : '—', AppTheme.chartColors[4])),
                                        ])
                                      : Row(children: [
                                          Expanded(child: _buildReportMetric(lang.t('Accuracy', 'Précision'), activeModel.bestAccuracy != null ? '${(activeModel.bestAccuracy! * 100).toStringAsFixed(1)}%' : '—', AppTheme.primaryBlue)),
                                          Expanded(child: _buildReportMetric(lang.t('Precision', 'Précision'), activeModel.precision != null ? '${(activeModel.precision! * 100).toStringAsFixed(1)}%' : '—', AppTheme.secondaryCyan)),
                                          Expanded(child: _buildReportMetric(lang.t('Recall', 'Rappel'), activeModel.recall != null ? '${(activeModel.recall! * 100).toStringAsFixed(1)}%' : '—', AppTheme.accentTeal)),
                                          Expanded(child: _buildReportMetric('F1', activeModel.f1Score != null ? activeModel.f1Score!.toStringAsFixed(3) : '—', AppTheme.chartColors[4])),
                                        ]),
                              const SizedBox(height: 24),
                            ],

                            // ── Step 4: Real XAI insights ────────
                            if (_sectionState['xai_explanations'] == true) ...[
                              Text(lang.t('XAI Insights', 'Insights XAI'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: AppTheme.muted, borderRadius: BorderRadius.circular(8)),
                                child: Text(_buildXaiInsights(lang, activeModel), style: const TextStyle(fontSize: 12)),
                              ),
                               if (activeModel != null && (activeModel.featureImportance?.isNotEmpty ?? false)) ...[
                                const SizedBox(height: 12),
                                _buildFeatureImportanceBars(activeModel.featureImportance!),
                              ],
                              const SizedBox(height: 24),
                            ],

                            // ── Preprocessing steps ──────────────
                            if (_sectionState['preprocessing_steps'] == true) ...[
                              Text(lang.t('Data Preprocessing Steps', 'Étapes de prétraitement'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              _buildReportInfoRow(lang.t('Missing Values', 'Valeurs manquantes'), lang.t('Handled via imputation or row removal', 'Gestion par imputation ou suppression')),
                              _buildReportInfoRow(lang.t('Feature Scaling', 'Normalisation'), lang.t('StandardScaler applied', 'StandardScaler appliqué')),
                              _buildReportInfoRow(lang.t('Encoding', 'Encodage'), lang.t('Categorical variables encoded', 'Variables catégorielles encodées')),
                              _buildReportInfoRow(lang.t('Train/Test Split', 'Découpage'), '80% / 20%'),
                              const SizedBox(height: 24),
                            ],

                            // ── Visualizations ───────────────────
                            if (_sectionState['visualizations'] == true) ...[
                              Text(lang.t('Visualizations & Charts', 'Visualisations et graphiques'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              if (activeModel != null) ...[
                                Text(lang.t('Metrics Summary', 'Résumé des métriques'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 8),
                                activeModel.taskType == 'regression'
                                  ? Row(children: [
                                      Expanded(child: _buildReportMetric('R²', activeModel.r2 != null ? activeModel.r2!.toStringAsFixed(3) : '—', AppTheme.primaryBlue)),
                                      Expanded(child: _buildReportMetric('MAE', activeModel.mae != null ? activeModel.mae!.toStringAsFixed(3) : '—', AppTheme.secondaryCyan)),
                                      Expanded(child: _buildReportMetric('RMSE', activeModel.rmse != null ? activeModel.rmse!.toStringAsFixed(3) : '—', AppTheme.accentTeal)),
                                    ])
                                  : Row(children: [
                                      Expanded(child: _buildReportMetric(lang.t('Accuracy', 'Précision'), activeModel.bestAccuracy != null ? '${(activeModel.bestAccuracy! * 100).toStringAsFixed(1)}%' : '—', AppTheme.primaryBlue)),
                                      Expanded(child: _buildReportMetric('F1', activeModel.f1Score != null ? activeModel.f1Score!.toStringAsFixed(3) : '—', AppTheme.secondaryCyan)),
                                      Expanded(child: _buildReportMetric('AUC', activeModel.auc != null ? activeModel.auc!.toStringAsFixed(3) : '—', AppTheme.accentTeal)),
                                    ]),
                                if (activeModel.featureImportance?.isNotEmpty ?? false) ...[
                                  const SizedBox(height: 12),
                                  Text(lang.t('Feature Importance Chart', "Graphique d'importance"), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 8),
                                  _buildFeatureImportanceBars(activeModel.featureImportance!),
                                ],
                              ] else
                                Text(lang.t('No model selected.', 'Aucun modèle sélectionné.'), style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
                              const SizedBox(height: 24),
                            ],

                            // ── Geographic map ───────────────────
                            if (_sectionState['geographic_map'] == true) ...[
                              Text(lang.t('Geographic Distribution Map', 'Carte de distribution géographique'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFBFDBFE))),
                                child: Row(children: [
                                  const Icon(Icons.map_outlined, color: Color(0xFF1E40AF), size: 18),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(
                                    lang.t('Navigate to Geospatial Map in the sidebar to view and export the geographic distribution.', 'Accédez à Carte géospatiale dans la barre latérale pour visualiser et exporter la distribution géographique.'),
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF1E40AF)),
                                  )),
                                ]),
                              ),
                              const SizedBox(height: 24),
                            ],

                            // ── Appendix ─────────────────────────
                            if (_sectionState['appendix'] == true) ...[
                              Text(lang.t('Appendix — Raw Data Tables', 'Annexe — Tableaux de données brutes'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              if (activeModel?.featureImportance?.isNotEmpty ?? false) ...[
                                Text(lang.t('Full Feature Importance', 'Importance complète des variables'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 6),
                                ...activeModel!.featureImportance!.map((e) => _buildReportInfoRow(
                                  e['feature']?.toString() ?? '?',
                                  (e['importance'] as num?)?.toDouble().toStringAsFixed(6) ?? '—',
                                )),
                              ] else
                                Text(lang.t('No feature importance data available.', 'Aucune donnée disponible.'), style: TextStyle(fontSize: 12, color: AppTheme.mutedForeground)),
                              const SizedBox(height: 24),
                            ],

                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // ── Right: Export Options Panel ───────────────────
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(lang.exportOptions, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 24),

                          Text(lang.exportFormat, style: const TextStyle(fontWeight: FontWeight.w500)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: _buildFormatButton('PDF', Icons.picture_as_pdf)),
                              const SizedBox(width: 8),
                              Expanded(child: _buildFormatButton(lang.t('Word', 'Word'), Icons.description)),
                              const SizedBox(width: 8),
                              Expanded(child: _buildFormatButton('HTML', Icons.html)),
                            ],
                          ),
                          const SizedBox(height: 24),

                          Text(lang.paperSize, style: const TextStyle(fontWeight: FontWeight.w500)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(child: _buildSizeButton('A4')),
                              const SizedBox(width: 8),
                              Expanded(child: _buildSizeButton('Letter')),
                            ],
                          ),
                          const SizedBox(height: 24),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(lang.includeCode),
                              Switch(
                                value: includeCode,
                                onChanged: (v) => setState(() => includeCode = v),
                                activeThumbColor: AppTheme.accentTeal,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          Text(lang.includeSections, style: const TextStyle(fontWeight: FontWeight.w500)),
                          const SizedBox(height: 12),
                          ..._sectionDefs.map(
                            (section) => CheckboxListTile(
                              title: Text(_sectionLabel(section.key, lang), style: const TextStyle(fontSize: 13)),
                              value: _sectionState[section.key] ?? true,
                              onChanged: (value) => setState(() => _sectionState[section.key] = value!),
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // ── Step 6: Real export button ─────────
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isExporting ? null : () => _exportReport(activeModel, dataset, auth, lang),
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue),
                              child: _isExporting
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : Text(lang.exportReport, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Step 7: Quick export buttons ─────────────
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        children: [
                          _buildExportButton(lang.exportModel, Icons.model_training, AppTheme.primaryBlue, () => _exportModelInfo(activeModel, lang)),
                          const SizedBox(height: 12),
                          _buildExportButton(lang.exportResults, Icons.table_chart, AppTheme.secondaryCyan, () => _exportResults(activeModel, lang)),
                          const SizedBox(height: 12),
                          _buildExportButton(lang.exportVisualizations, Icons.image, AppTheme.accentTeal, () {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(lang.t('Go to the Visualization page to export charts.', 'Allez sur la page Visualisation pour exporter les graphiques.')),
                              backgroundColor: AppTheme.accentTeal,
                            ));
                          }),
                          const SizedBox(height: 12),
                          _buildExportButton(lang.exportXai, Icons.psychology, AppTheme.chartColors[4], () => _exportXai(activeModel, lang)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Helper widgets ────────────────────────────────────────────

    // ── XAI SVG bar chart for HTML export ────────────────────────
    String _buildXaiSvgBars(List<Map<String, dynamic>> items, String color) {
      if (items.isEmpty) return '';
      final top = items.take(8).toList();
      final maxV = (top.first['importance'] as num?)?.toDouble() ?? 1.0;
      const barH = 24;
      const gap = 8;
      final svgH = top.length * (barH + gap) + 30;
      final bars = StringBuffer();
      for (int i = 0; i < top.length; i++) {
        final name = top[i]['feature']?.toString() ?? '?';
        final val = (top[i]['importance'] as num?)?.toDouble() ?? 0.0;
        final barW = maxV > 0 ? (val / maxV * 300).toStringAsFixed(1) : '0';
        final y = 20 + i * (barH + gap);
        bars.write('<text x="0" y="${y + 16}" font-size="10" fill="#374151">$name</text>');
        bars.write('<rect x="130" y="$y" width="$barW" height="$barH" rx="3" fill="$color" opacity="0.85"/>');
        bars.write('<text x="${130 + double.parse(barW) + 5}" y="${y + 16}" font-size="10" fill="#6b7280">${val.toStringAsFixed(3)}</text>');
      }
      return '<svg width="500" height="$svgH" xmlns="http://www.w3.org/2000/svg">'
             '<text x="0" y="14" font-size="11" font-weight="bold" fill="#1a4fa0">Feature Importance</text>'
             '${bars.toString()}</svg>';
    }

    Widget _buildFeatureImportanceBars(List<Map<String, dynamic>> fi) {
    if (fi.isEmpty) return const SizedBox.shrink();
    List<Map<String, dynamic>> safeFi;
    try {
      safeFi = fi.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return const SizedBox.shrink();
    }
    final sorted = [...safeFi]..sort((a, b) {
        final av = (a['importance'] as num?)?.toDouble() ?? 0;
        final bv = (b['importance'] as num?)?.toDouble() ?? 0;
        return bv.compareTo(av);
      });
    final top = sorted.take(5).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    final maxVal = (top.first['importance'] as num?)?.toDouble() ?? 1.0;
    if (maxVal == 0) return const SizedBox.shrink();

    return Column(
      children: top.map((e) {
        final name = e['feature']?.toString() ?? '?';
        final val = (e['importance'] as num?)?.toDouble() ?? 0;
        final ratio = maxVal > 0 ? val / maxVal : 0.0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(width: 100, child: Text(name, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 8),
              Expanded(
                child: Stack(
                  children: [
                    Container(height: 14, decoration: BoxDecoration(color: AppTheme.muted, borderRadius: BorderRadius.circular(4))),
                    FractionallySizedBox(
                      widthFactor: ratio.clamp(0.0, 1.0),
                      child: Container(height: 14, decoration: BoxDecoration(color: AppTheme.primaryBlue.withOpacity(0.7), borderRadius: BorderRadius.circular(4))),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(val.toStringAsFixed(2), style: const TextStyle(fontSize: 11)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFormatButton(String format, IconData icon) {
    final isSelected = selectedFormat == format;
    return GestureDetector(
      onTap: () => setState(() => selectedFormat = format),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? AppTheme.primaryBlue : AppTheme.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? Colors.white : AppTheme.foregroundText, size: 20),
            const SizedBox(height: 4),
            Text(format, style: TextStyle(color: isSelected ? Colors.white : AppTheme.foregroundText, fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      ),
    );
  }

  Widget _buildSizeButton(String size) {
    final isSelected = selectedPaperSize == size;
    return GestureDetector(
      onTap: () => setState(() => selectedPaperSize = size),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? AppTheme.primaryBlue : AppTheme.border),
        ),
        child: Text(size, textAlign: TextAlign.center, style: TextStyle(color: isSelected ? Colors.white : AppTheme.foregroundText, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }

  Widget _buildExportButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: color),
        label: Text(label, style: TextStyle(color: color)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color.withOpacity(0.5)),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildReportInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label:', style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(width: 8),
          Expanded(child: Text(value, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  Widget _buildReportMetric(String label, String value, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: TextStyle(fontSize: 10, color: AppTheme.mutedForeground), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _SectionDef {
  final String key;
  final bool defaultOn;
  const _SectionDef(this.key, this.defaultOn);
}