import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfPurchaseOrderService {
  final Map<String, dynamic> orderData;

  PdfPurchaseOrderService({required this.orderData});

  Future<Uint8List> createPurchaseOrder() async {
    // Load Assets (fonts and logo)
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

    // A4 page format for purchase order
    const pageFormat = PdfPageFormat.a4;

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (context) => _buildContent(context, logo, orderData),
      ),
    );
    return pdf.save();
  }

  pw.Widget _buildContent(
      pw.Context context, pw.MemoryImage logo, Map<String, dynamic> data) {
    final formatter = NumberFormat("#,##0");
    final orderItems = (data['OrderItems'] as List? ?? []);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildHeader(logo),
        pw.SizedBox(height: 20),
        _buildOrderInfo(data),
        pw.SizedBox(height: 20),
        _buildSupplierInfo(data),
        pw.SizedBox(height: 20),
        _buildOrderTable(context, orderItems, formatter),
        pw.SizedBox(height: 20),
        _buildTotal(context, formatter, data),
        pw.SizedBox(height: 30),
        _buildFooter(),
      ],
    );
  }

  pw.Widget _buildHeader(pw.MemoryImage logo) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              children: [
                pw.SizedBox(height: 60, width: 60, child: pw.Image(logo)),
                pw.SizedBox(width: 10),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('້ຮານ Long Story Comic',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 18)),
                    pw.Text('ນະຄອນຫລວງວຽງຈັນ',
                        style: pw.TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('ໃບັ່ສງື້ຊິສນ້ຄາ',
                style:
                    pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 24)),
            pw.Text('PURCHASE ORDER',
                style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700)),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildOrderInfo(Map<String, dynamic> data) {
    return pw.Container(
      padding: pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('ໍ້ຂູມນການັ່ສງື່ຊ',
              style:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildInfoRow(
                    'ເລກີທໃບັ່ສງື້ຊ:', '#${data['OrderID'] ?? 'N/A'}'),
              ),
              pw.Expanded(
                child: _buildInfoRow(
                    'ັວນີທັ່ສງື້ຊ:', '${data['OrderDate'] ?? 'N/A'}'),
              ),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildInfoRow(
                    'ເວລາັ່ສງື້ຊ:', '${data['OrderTime'] ?? 'N/A'}'),
              ),
              pw.Expanded(
                child: _buildInfoRow(
                    'ູ້ຜ້ສາງໃບັ່ສງື້ຊ:', '${data['EmployeeName'] ?? 'N/A'}'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSupplierInfo(Map<String, dynamic> data) {
    return pw.Container(
      padding: pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('ໍ້ຂູມນູ້ຜສະໜອງ',
              style:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
          pw.SizedBox(height: 10),
          _buildInfoRow('ື່ຊູ້ຜສະໜອງ:', '${data['SupplierName'] ?? 'N/A'}'),
          pw.SizedBox(height: 5),
          _buildInfoRow('ເີບໂທລະັສບ:', '${data['SupplierContact'] ?? 'N/A'}'),
          if (data['Notes'] != null && data['Notes'].toString().isNotEmpty) ...[
            pw.SizedBox(height: 5),
            _buildInfoRow('ໝາຍເຫດ:', '${data['Notes']}'),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildInfoRow(String label, String value) => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(label, style: pw.TextStyle(fontSize: 12)),
          ),
          pw.Expanded(
            child: pw.Text(value, style: pw.TextStyle(fontSize: 12)),
          ),
        ],
      );

  pw.Widget _buildOrderTable(
      pw.Context context, List orderItems, NumberFormat formatter) {
    final headers = ['ໍລາັດບ', 'ລາຍການິສນ້ຄາ', 'ໍຈານວນ', 'ລາຄາໍນາເົ້ຂາ', 'ລວມ'];
    final data = orderItems.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      return [
        '${index + 1}',
        item['ProductName'] ?? 'N/A',
        '${item['OrderQuantity'] ?? 0}',
        '${formatter.format(item['ImportPrice'] ?? 0)} ີກບ',
        '${formatter.format(item['TotalCost'] ?? 0)} ີກບ',
      ];
    }).toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('ລາຍການິສນ້ຄາີ່ທັ່ສງື້ຊ',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
        pw.SizedBox(height: 10),
        pw.Table.fromTextArray(
          headers: headers,
          data: data,
          border: pw.TableBorder.all(color: PdfColors.grey400),
          headerStyle:
              pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellPadding: const pw.EdgeInsets.all(8),
          columnWidths: {
            0: const pw.FlexColumnWidth(1),
            1: const pw.FlexColumnWidth(4),
            2: const pw.FlexColumnWidth(1.5),
            3: const pw.FlexColumnWidth(2),
            4: const pw.FlexColumnWidth(2),
          },
          cellAlignments: {
            0: pw.Alignment.center,
            1: pw.Alignment.centerLeft,
            2: pw.Alignment.center,
            3: pw.Alignment.centerRight,
            4: pw.Alignment.centerRight,
          },
        ),
      ],
    );
  }

  pw.Widget _buildTotal(
      pw.Context context, NumberFormat formatter, Map<String, dynamic> data) {
    final totalItems = data['TotalItems'] ?? 0;
    final totalAmount = data['TotalAmount'] ?? 0;

    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 200,
        padding: pw.EdgeInsets.all(15),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400),
          borderRadius: pw.BorderRadius.circular(5),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildTotalRow('ໍຈານວນັທງົໝດ:', '$totalItems ັອນ'),
            pw.SizedBox(height: 5),
            pw.Divider(),
            _buildTotalRow(
                'ຍອດລວມັທງົໝດ:', '${formatter.format(totalAmount)} ີກບ',
                isBold: true),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildTotalRow(String title, String value, {bool isBold = false}) {
    final style = isBold
        ? pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)
        : pw.TextStyle(fontSize: 11);
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [pw.Text(title, style: style), pw.Text(value, style: style)],
    );
  }

  pw.Widget _buildFooter() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('ໝາຍເຫດ:',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
        pw.SizedBox(height: 5),
        pw.Text('- ກະຸລນາກວດສອບິສນ້ຄາໃ້ຫົຄບ້ຖວນ່ກອນການັຈດົ່ສງ',
            style: pw.TextStyle(fontSize: 10)),
        pw.Text('- ໃບັ່ສງື້ຊີ້ນີມົຜນັບງັຄບໃ້ຊ 30 ັວນ',
            style: pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 30),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('້ຜູັ່ສງື້ຊ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 40),
                pw.Text('ລາຍເັຊນ: _________________'),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('້ຜູສະໜອງ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 40),
                pw.Text('ລາຍເັຊນ: _________________'),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Future<void> saveAndPrintPurchaseOrder() async {
    try {
      final bytes = await createPurchaseOrder();
      final String suggestedName = 'PurchaseOrder-#${orderData['OrderID']}.pdf';
      await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => bytes, name: suggestedName);
    } catch (e) {
      print("Error printing purchase order: $e");
    }
  }
}
