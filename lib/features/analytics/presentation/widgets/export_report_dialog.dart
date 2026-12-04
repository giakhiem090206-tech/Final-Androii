import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';

class ExportReportDialog extends ConsumerStatefulWidget {
  const ExportReportDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const ExportReportDialog(),
    );
  }

  @override
  ConsumerState<ExportReportDialog> createState() => _ExportReportDialogState();
}

class _ExportReportDialogState extends ConsumerState<ExportReportDialog> {
  bool _isExporting = false;
  String? _statusMessage;

  @override
  Widget build(BuildContext context) {
    final period = ref.watch(analyticsPeriodProvider);
    final summary = ref.watch(analyticsSummaryProvider);
    final transactions = ref.watch(periodTransactionsProvider);
    final categoryMap = ref.watch(categoryMapProvider);
    final exportService = ref.watch(exportReportServiceProvider);
    final theme = Theme.of(context);

    final periodLabel = DateFormat('MMMM yyyy').format(period.startDate);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Export Financial Report',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: _isExporting ? null : () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Export summary and transaction data for $periodLabel (${transactions.length} items)',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 20),

          if (_isExporting) ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(_statusMessage ?? 'Preparing export file...'),
                  ],
                ),
              ),
            ),
          ] else ...[
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.red[50], shape: BoxShape.circle),
                child: const Icon(Icons.picture_as_pdf, color: Colors.red),
              ),
              title: const Text('Export PDF Statement'),
              subtitle: const Text('Formatted document with summary cards, tables, and breakdown'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                setState(() {
                  _isExporting = true;
                  _statusMessage = 'Generating PDF report...';
                });
                try {
                  final pdfBytes = await exportService.generatePdfReport(
                    title: 'Monthly Financial Statement',
                    periodName: periodLabel,
                    summary: summary,
                    transactions: transactions,
                    categoryMap: categoryMap,
                  );
                  await exportService.sharePdfReport(
                    pdfBytes,
                    filename: 'Financial_Report_${DateFormat('yyyy_MM').format(period.startDate)}.pdf',
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to export PDF: $e')),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() => _isExporting = false);
                    Navigator.pop(context);
                  }
                }
              },
            ),
            const Divider(),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.green[50], shape: BoxShape.circle),
                child: const Icon(Icons.table_chart, color: Colors.green),
              ),
              title: const Text('Export Excel Sheet (.xlsx)'),
              subtitle: const Text('2 sheets: Transactions table + Category Totals summary'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                setState(() {
                  _isExporting = true;
                  _statusMessage = 'Building Excel spreadsheet...';
                });
                try {
                  final excelBytes = exportService.generateExcelReport(
                    transactions: transactions,
                    summary: summary,
                    categoryMap: categoryMap,
                  );
                  await exportService.shareExcelReport(
                    excelBytes,
                    filename: 'Financial_Data_${DateFormat('yyyy_MM').format(period.startDate)}.xlsx',
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to export Excel: $e')),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() => _isExporting = false);
                    Navigator.pop(context);
                  }
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}
