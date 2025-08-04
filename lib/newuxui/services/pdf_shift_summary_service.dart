import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfShiftSummaryService {
  final Map<String, dynamic> summaryData;
  final String employeeName;

  PdfShiftSummaryService({
    required this.summaryData,
    required this.employeeName,
  });

  Future<Uint8List> _createPdf() async {
    // --- 1. โหลดไฟล์รูปภาพโลโก้ (เหมือนใน pdf_invoice_service) ---
    final logo = pw.MemoryImage(
        (await rootBundle.load('assets/images/book-seeklogo.png'))
            .buffer
            .asUint8List());

    final fontData =
        await rootBundle.load("assets/fonts/NotoSansLao-Regular.ttf");
    final boldFontData =
        await rootBundle.load("assets/fonts/NotoSansLao-Bold.ttf");
    final ttf = pw.Font.ttf(fontData);
    final boldTtf = pw.Font.ttf(boldFontData);
    final theme = pw.ThemeData.withFont(base: ttf, bold: boldTtf);

    final doc = pw.Document(theme: theme);
    final formatter = NumberFormat("#,##0.00");
    const pageFormat = PdfPageFormat.roll80;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (pw.Context context) {
          final diff = summaryData['CashDifference'];
          final shiftName = summaryData['ShiftName'] ?? 'ກະທົ່ວໄປ';

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              // --- 2. เพิ่ม Widget สำหรับแสดงโลโก้ ---
              pw.SizedBox(height: 60, width: 60, child: pw.Image(logo)),
              pw.SizedBox(height: 8),

              pw.Text('*** ສະຫຸລບຍອດຂາຍປະໍຈາກະ ***',
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: 9)),
              pw.Divider(height: 12),
              _buildPdfRow('ກະ ID:', '${summaryData['ShiftID']}'),
              _buildPdfRow('ື່ຊກະ:', shiftName),
              _buildPdfRow('ພະັນກງານ:', employeeName),
              pw.SizedBox(height: 4),
              _buildPdfRow(
                  'ເວລາເີປດ:',
                  DateFormat('HH:mm dd/MM/yy')
                      .format(DateTime.parse(summaryData['ShiftStartTime']))),
              _buildPdfRow(
                  'ເວລາິປດ:',
                  DateFormat('HH:mm dd/MM/yy')
                      .format(DateTime.parse(summaryData['ShiftEndTime']))),
              pw.Divider(height: 12),
              _buildPdfRow('ຍອດຂາຍລວມ:',
                  '${formatter.format(summaryData['TotalSales'])} ີກບ'),
              _buildPdfRow('ຍອດຂາຍ (ເິງນົສດ):',
                  '${formatter.format(summaryData['TotalCashSales'])} ີກບ'),
              pw.SizedBox(height: 6),
              _buildPdfRow('ເິງນທອນເີ່ລມົ້ຕນ:',
                  '${formatter.format(summaryData['OpeningFloat'])} ີກບ'),
              _buildPdfRow('ຍອດເິງນີ່ທຄວນີມ:',
                  '${formatter.format(summaryData['ExpectedCash'])} ີກບ'),
              _buildPdfRow('ຍອດເິງນີ່ທັນບໄດ້:',
                  '${formatter.format(summaryData['ClosingFloat'])} ີກບ'),
              pw.Divider(height: 12),
              _buildPdfRow('ເິງນເີກນ/ຂາດ:', '${formatter.format(diff)} ີກບ',
                  isBold: true),
              pw.SizedBox(height: 8),
              if (summaryData['Notes'] != null &&
                  summaryData['Notes'].isNotEmpty)
                pw.Text('ໝາຍເຫດ: ${summaryData['Notes']}'),
            ],
          );
        },
      ),
    );
    return doc.save();
  }

  pw.Widget _buildPdfRow(String label, String value, {bool isBold = false}) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 7)),
          pw.Text(value,
              style: pw.TextStyle(
                  fontSize: 7,
                  fontWeight:
                      isBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ],
      ),
    );
  }

  Future<void> saveAndPrintSummary() async {
    try {
      final bytes = await _createPdf();
      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => bytes);
    } catch (e) {
      print("Error printing shift summary: $e");
    }
  }
}
