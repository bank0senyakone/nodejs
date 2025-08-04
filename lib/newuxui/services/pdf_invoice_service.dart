import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfInvoiceService {
  final Map<String, dynamic> transactionData;

  PdfInvoiceService({required this.transactionData});

  Future<Uint8List> createInvoice() async {
    // โหลด Assets (ฟอนต์และโลโก้)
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

    final pdf =
        pw.Document(theme: pw.ThemeData.withFont(base: ttf, bold: boldTtf));

    // กำหนดขนาดกระดาษใบเสร็จ (80mm)
    const pageFormat = PdfPageFormat(80 * PdfPageFormat.mm, double.infinity,
        marginAll: 5 * PdfPageFormat.mm);

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (context) => _buildContent(context, logo, transactionData),
      ),
    );
    return pdf.save();
  }

  pw.Widget _buildContent(
      pw.Context context, pw.MemoryImage logo, Map<String, dynamic> data) {
    final formatter = NumberFormat("#,##0");
    final details = (data['SaleDetails'] as List);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.SizedBox(height: 60, width: 60, child: pw.Image(logo)),
        pw.SizedBox(height: 8),
        pw.Text('້ຮານ Long Story Comic',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
        pw.Text('ນະຄອນຫລວງວຽງັຈນ', style: pw.TextStyle(fontSize: 10)),
        pw.Divider(height: 20),
        _buildInfoRow('ເລກິບນ:', '#${data['SellID']}'),
        _buildInfoRow('ັວນີທ:', '${data['Date']} ${data['Time']}'),
        _buildInfoRow('ພະັນກງານ:', '${data['EmployeeName'] ?? 'N/A'}'),
        pw.Divider(height: 20),
        _buildInvoiceTable(context, details, formatter),
        pw.Divider(),
        _buildTotal(context, formatter, data),
        pw.SizedBox(height: 20),
        // --- Barcode ถูกลบออกแล้ว ---
        pw.Text('ຂອບໃຈີທມາຸອດູໜນ',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
      ],
    );
  }

  pw.Widget _buildInfoRow(String label, String value) => pw.Padding(
        padding: pw.EdgeInsets.symmetric(vertical: 1.5),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: pw.TextStyle(fontSize: 9)),
            pw.Text(value, style: pw.TextStyle(fontSize: 9))
          ],
        ),
      );

  pw.Widget _buildInvoiceTable(
      pw.Context context, List saleDetails, NumberFormat formatter) {
    final headers = ['ລາຍການ', 'ໍຈານວນ', 'ລາຄາ', 'ລວມ'];
    final data = saleDetails.map((item) {
      return [
        item['ProductName'] ?? 'N/A', // ใช้ key ที่ถูกต้อง
        item['SellQty'].toString(),
        formatter.format(item['Price']),
        formatter.format(double.tryParse(item['Total'].toString()) ?? 0),
      ];
    }).toList();

    return pw.Table.fromTextArray(
      headers: headers,
      data: data,
      border: null,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 7),
      cellStyle: const pw.TextStyle(fontSize: 6), // ลดขนาดฟอนต์
      cellPadding: const pw.EdgeInsets.symmetric(
          vertical: 4.0, horizontal: 2.0), // เพิ่มระยะห่าง
      columnWidths: {
        0: const pw.FlexColumnWidth(3.5),
        1: const pw.FlexColumnWidth(2),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FlexColumnWidth(2),
      },
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.center,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
      },
    );
  }

  pw.Widget _buildTotal(
      pw.Context context, NumberFormat formatter, Map<String, dynamic> data) {
    final grandTotal =
        double.tryParse(data['GrandTotal']?.toString() ?? '0') ?? 0;
    final money = double.tryParse(data['Money']?.toString() ?? '0') ?? 0;
    final change = double.tryParse(data['Change']?.toString() ?? '0') ?? 0;

    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Row(
        children: [
          pw.Spacer(flex: 4),
          pw.Expanded(
            flex: 6,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildTotalRow(
                    'ຍອດລວມ:', '${formatter.format(grandTotal)} ີກບ'),
                _buildTotalRow(
                    'ເິງນີທໄ້ດ້ຮບ:', '${formatter.format(money)} ີກບ'),
                pw.Divider(),
                _buildTotalRow('ເິງນທອນ:', '${formatter.format(change)} ີກບ',
                    isBold: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTotalRow(String title, String value, {bool isBold = false}) {
    final style = isBold
        ? pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)
        : pw.TextStyle(fontSize: 9);
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [pw.Text(title, style: style), pw.Text(value, style: style)],
    );
  }

  Future<void> saveAndPrintInvoice() async {
    try {
      final bytes = await createInvoice();
      final String suggestedName = 'Bill-#${transactionData['SellID']}.pdf';
      await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => bytes, name: suggestedName);
    } catch (e) {
      print("Error printing invoice: $e");
    }
  }
}
