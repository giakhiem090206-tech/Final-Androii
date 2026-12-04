import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/category_entity.dart';
import '../entities/analytics_summary.dart';
import '../../../../core/utils/currency_formatter.dart';

class ExportReportService {
  /// Generates a formatted PDF report document as Uint8List bytes.
  Future<Uint8List> generatePdfReport({
    required String title,
    required String periodName,
    required AnalyticsSummary summary,
    required List<TransactionEntity> transactions,
    required Map<String, CategoryEntity> categoryMap,
  }) async {
    final pdf = pw.Document();
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Title Header
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      title,
                      style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text('Period: $periodName', style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Final APP Report', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
                    pw.Text('Generated: ${dateFormat.format(DateTime.now())}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                  ],
                ),
              ],
            ),
            pw.Divider(thickness: 1, color: PdfColors.grey300),
            pw.SizedBox(height: 12),

            // Summary Highlights Cards
            pw.Text('Financial Summary', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _pdfStatColumn('Total Income', _pdfMoney(summary.totalIncomeMajor), PdfColors.green700),
                  _pdfStatColumn('Total Expense', _pdfMoney(summary.totalExpenseMajor), PdfColors.red700),
                  _pdfStatColumn('Net Savings', _pdfMoney(summary.netSavingsMajor), summary.netSavingsMinor >= 0 ? PdfColors.blue700 : PdfColors.red700),
                  _pdfStatColumn('Savings Rate', '${summary.savingsRate.toStringAsFixed(1)}%', PdfColors.orange800),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Top Categories Breakdown Table
            if (summary.topCategories.isNotEmpty) ...[
              pw.Text('Top Expense Categories', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.TableHelper.fromTextArray(
                headers: ['Category', 'Amount', 'Percentage', 'Transactions'],
                data: summary.topCategories.map((c) {
                  return [
                    c.categoryName,
                    _pdfMoney(c.totalMajor),
                    '${c.percentage.toStringAsFixed(1)}%',
                    '${c.transactionCount}',
                  ];
                }).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blue700),
                cellAlignment: pw.Alignment.centerLeft,
                rowDecoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.5)),
                ),
              ),
              pw.SizedBox(height: 16),
            ],

            // Transaction Detail Table
            pw.Text('Transaction Log (${transactions.length} items)', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            if (transactions.isEmpty)
              pw.Text('No transactions recorded for this period.', style: const pw.TextStyle(color: PdfColors.grey600))
            else
              pw.TableHelper.fromTextArray(
                headers: ['Date', 'Title', 'Type', 'Category', 'Amount'],
                data: transactions.take(100).map((tx) {
                  final catName = categoryMap[tx.categoryId]?.name ?? 'Uncategorized';
                  final dateStr = DateFormat('yyyy-MM-dd').format(tx.date);
                  final amtStr = _pdfMoney(tx.amountMinor / 100.0, currencyCode: tx.currency);
                  final typeStr = tx.type.name.toUpperCase();
                  return [dateStr, tx.title, typeStr, catName, amtStr];
                }).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.grey800),
                cellAlignment: pw.Alignment.centerLeft,
                rowDecoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.5)),
                ),
              ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static String _pdfMoney(num amount, {String currencyCode = 'VND'}) =>
      CurrencyFormatter.format(amount, currencyCode: currencyCode).replaceAll('₫', 'VND');

  static pw.Widget _pdfStatColumn(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
        pw.SizedBox(height: 4),
        pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }

  /// Generates an Excel (.xlsx) workbook with 2 sheets: "Transactions" and "Category Totals".
  Uint8List generateExcelReport({
    required List<TransactionEntity> transactions,
    required AnalyticsSummary summary,
    required Map<String, CategoryEntity> categoryMap,
  }) {
    final excel = Excel.createExcel();

    // Sheet 1: Transactions
    final String txSheetName = 'Transactions';
    excel.rename('Sheet1', txSheetName);
    final Sheet txSheet = excel[txSheetName];

    // Header row
    txSheet.appendRow([
      TextCellValue('ID'),
      TextCellValue('Date'),
      TextCellValue('Title'),
      TextCellValue('Type'),
      TextCellValue('Category'),
      TextCellValue('Amount'),
      TextCellValue('Currency'),
      TextCellValue('Payee'),
      TextCellValue('Note'),
    ]);

    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
    for (final tx in transactions) {
      final catName = categoryMap[tx.categoryId]?.name ?? 'Uncategorized';
      txSheet.appendRow([
        TextCellValue(tx.id),
        TextCellValue(dateFormat.format(tx.date)),
        TextCellValue(tx.title),
        TextCellValue(tx.type.name),
        TextCellValue(catName),
        DoubleCellValue(tx.amountMinor / 100.0),
        TextCellValue(tx.currency),
        TextCellValue(tx.payee ?? ''),
        TextCellValue(tx.note ?? ''),
      ]);
    }

    // Sheet 2: Category Totals
    final String catSheetName = 'Category Totals';
    final Sheet catSheet = excel[catSheetName];

    catSheet.appendRow([
      TextCellValue('Category Name'),
      TextCellValue('Total Amount'),
      TextCellValue('Percentage'),
      TextCellValue('Transaction Count'),
    ]);

    for (final cat in summary.topCategories) {
      catSheet.appendRow([
        TextCellValue(cat.categoryName),
        DoubleCellValue(cat.totalMajor),
        DoubleCellValue(cat.percentage),
        IntCellValue(cat.transactionCount),
      ]);
    }

    final bytes = excel.save();
    return Uint8List.fromList(bytes ?? []);
  }

  /// Trigger OS Share sheet for generated PDF bytes.
  Future<void> sharePdfReport(Uint8List pdfBytes, {String filename = 'financial_report.pdf'}) async {
    await Printing.sharePdf(bytes: pdfBytes, filename: filename);
  }

  /// Trigger OS Share sheet for generated Excel bytes.
  Future<void> shareExcelReport(Uint8List excelBytes, {String filename = 'financial_report.xlsx'}) async {
    // Printing.sharePdf shares arbitrary bytes; the .xlsx extension lets the OS pick the right app.
    await Printing.sharePdf(bytes: excelBytes, filename: filename);
  }
}
