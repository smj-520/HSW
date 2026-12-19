import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:printing/printing.dart';

import './app_i18n.dart';
import '../utils/app_messages.dart';
import '../utils/formatters.dart';
import '../utils/wallet_tc_logic.dart';
import '../models/report_model.dart';
import '../widgets/report_widgets.dart';

class PdfService {
  Future<String?> downloadReport(ReportModel report) async {
    final blocked = downloadReportError(
      hasData: report.hasData,
      storageAllowed: true,
    );
    if (blocked != null) return blocked;
    try {
      final permission = await Permission.storage.request();
      if (permission.isPermanentlyDenied) {
        return AppMessages.permissionRequired;
      }
      final title = report.isWeekly
          ? AppI18n.ts(en: 'Weekly Financial Report', ar: 'التقرير المالي الأسبوعي')
          : AppI18n.ts(en: 'Monthly Financial Report', ar: 'التقرير المالي الشهري');
      final period = report.isWeekly
          ? weekPeriodLabel(report.startDate, report.endDate)
          : monthPeriodLabel(report.startDate);
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          build: (context) {
            return [
              pw.Text(title, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text('${AppI18n.ts(en: 'Period', ar: 'الفترة')}: $period'),
              pw.SizedBox(height: 16),
              pw.Text('${AppI18n.ts(en: 'Total income', ar: 'إجمالي الدخل')}: ${formatOmr(report.totalIncome)}'),
              pw.Text('${AppI18n.ts(en: 'Total expenses', ar: 'إجمالي المصروفات')}: ${formatOmr(report.totalExpense)}'),
              pw.Text('${AppI18n.ts(en: 'Balance', ar: 'الرصيد')}: ${formatOmr(report.balance)}'),
              pw.Text('${AppI18n.ts(en: 'Savings', ar: 'الادخار')}: ${formatOmr(report.totalSaving)}'),
              pw.SizedBox(height: 16),
              pw.Text(
                AppI18n.ts(en: 'Expenses by category', ar: 'المصروفات حسب الفئة'),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              if (report.categoryTotals.isEmpty)
                pw.Text(AppI18n.ts(en: 'No expenses in this period', ar: 'لا مصروفات في هذه الفترة'))
              else
                for (final item in report.categoryTotals)
                  pw.Text(
                    '${item.name}: ${formatOmr(item.amountBaisa)} (${(item.percent * 100).round()}%)',
                  ),
              pw.SizedBox(height: 16),
              pw.Text(
                AppI18n.ts(en: 'Transactions', ar: 'المعاملات'),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              for (final tx in report.transactions)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Text(
                    '${DateFormat('yyyy-MM-dd').format(tx.date.toLocal())}  ${tx.title}  (${tx.type})  ${formatOmr(tx.amountBaisa)}',
                  ),
                ),
            ];
          },
        ),
      );
      final bytes = await doc.save();
      final filename = report.isWeekly
          ? 'weekly-financial-report.pdf'
          : 'monthly-financial-report.pdf';
      return await _saveAndSharePdf(bytes: bytes, filename: filename);
    } catch (e) {
      return 'Could not download the report.';
    }
  }

  Future<String?> _saveAndSharePdf({
    required Uint8List bytes,
    required String filename,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes);
    await OpenFilex.open(file.path);
    await Printing.sharePdf(bytes: bytes, filename: filename);
    return null;
  }

  Future<String?> downloadBillerReport({
    required String period,
    required String billerLabel,
    required int totalAmount,
    required int billCount,
    required Map<String, int> totalsByBiller,
    required List<BillerReportLine> lines,
    required bool allBillers,
  }) async {
    final hasData = billCount > 0 || totalAmount > 0 || totalsByBiller.values.any((n) => n > 0);
    final blocked = downloadReportError(hasData: hasData, storageAllowed: true);
    if (blocked != null) return blocked;
    try {
      final permission = await Permission.storage.request();
      if (permission.isPermanentlyDenied) {
        return AppMessages.permissionRequired;
      }
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          build: (context) {
            return [
              pw.Text(
                AppI18n.ts(en: 'Billers Report', ar: 'تقرير الجهات'),
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              pw.Text('${AppI18n.ts(en: 'Period', ar: 'الفترة')}: $period'),
              pw.Text('${AppI18n.ts(en: 'Biller', ar: 'الجهة')}: $billerLabel'),
              pw.Text('${AppI18n.ts(en: 'Total bills', ar: 'إجمالي الفواتير')}: $billCount'),
              pw.Text('${AppI18n.ts(en: 'Total amount', ar: 'إجمالي المبلغ')}: ${formatOmr(totalAmount)}'),
              if (allBillers) ...[
                pw.SizedBox(height: 16),
                pw.Text(
                  AppI18n.ts(en: 'Total for every biller', ar: 'الإجمالي لكل جهة'),
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 8),
                for (final entry in totalsByBiller.entries)
                  pw.Text('${entry.key}: ${formatOmr(entry.value)}'),
              ],
              if (lines.isNotEmpty) ...[
                pw.SizedBox(height: 16),
                pw.Text(
                  AppI18n.ts(en: 'Bills', ar: 'الفواتير'),
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 8),
                for (final line in lines)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Text(
                      '${DateFormat('yyyy-MM-dd').format(line.date)}  ${line.name}  ${formatOmr(line.amountBaisa)}',
                    ),
                  ),
              ],
            ];
          },
        ),
      );
      final bytes = await doc.save();
      return await _saveAndSharePdf(bytes: bytes, filename: 'billers-report.pdf');
    } catch (e) {
      return 'Could not download the report.';
    }
  }

  Future<String?> downloadAdminOverview({
    required String period,
    required int totalUsers,
    required int newUsers,
    required int activeUsers,
    required int inactiveUsers,
    required List<({String name, double percent})> categories,
  }) async {
    final blocked = downloadReportError(hasData: true, storageAllowed: true);
    if (blocked != null) return blocked;
    try {
      final permission = await Permission.storage.request();
      if (permission.isPermanentlyDenied) {
        return AppMessages.permissionRequired;
      }
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          build: (context) {
            return [
              pw.Text(
                AppI18n.ts(en: 'Admin Reports', ar: 'تقارير المسؤول'),
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              pw.Text('${AppI18n.ts(en: 'Period', ar: 'الفترة')}: $period'),
              pw.SizedBox(height: 16),
              pw.Text(
                '${AppI18n.ts(en: 'Total Users', ar: 'إجمالي المستخدمين')}: $totalUsers',
              ),
              pw.Text(
                '${AppI18n.ts(en: 'New Users', ar: 'مستخدمون جدد')}: $newUsers',
              ),
              pw.Text(
                '${AppI18n.ts(en: 'Active Users', ar: 'مستخدمون نشطون')}: $activeUsers',
              ),
              pw.Text(
                '${AppI18n.ts(en: 'Inactive Users', ar: 'غير نشطين')}: $inactiveUsers',
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                AppI18n.ts(
                  en: 'Most Used Categories',
                  ar: 'أكثر الفئات استخداماً',
                ),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              if (categories.isEmpty)
                pw.Text(
                  AppI18n.ts(
                    en: 'No expense transactions in this period',
                    ar: 'لا توجد معاملات مصروف في هذه الفترة',
                  ),
                )
              else
                for (final item in categories) ...[
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Expanded(child: pw.Text(item.name)),
                            pw.Text('${item.percent.toStringAsFixed(1)}%'),
                          ],
                        ),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          height: 10,
                          width: double.infinity,
                          color: PdfColors.grey300,
                          child: pw.Align(
                            alignment: pw.Alignment.centerLeft,
                            child: pw.Container(
                              height: 10,
                              width: (item.percent.clamp(0, 100) / 100) * 400,
                              color: PdfColors.green700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
            ];
          },
        ),
      );
      final bytes = await doc.save();
      return await _saveAndSharePdf(bytes: bytes, filename: 'admin-reports.pdf');
    } catch (e) {
      return 'Could not download the report.';
    }
  }
}

class BillerReportLine {
  const BillerReportLine({
    required this.name,
    required this.date,
    required this.amountBaisa,
  });

  final String name;
  final DateTime date;
  final int amountBaisa;
}
