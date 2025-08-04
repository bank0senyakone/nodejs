import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lect2/newuxui/DBpath.dart';
import 'package:flutter_lect2/newuxui/page/login/login_screen.dart';
import 'package:flutter_lect2/newuxui/services/pdf_shift_summary_service.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ShiftSummaryPage extends StatefulWidget {
  // <--- แก้ไขเป็น StatefulWidget
  final Map<String, dynamic> shiftData;
  final double closingFloat;
  final String notes;

  const ShiftSummaryPage({
    Key? key,
    required this.shiftData,
    required this.closingFloat,
    required this.notes,
  }) : super(key: key);

  @override
  State<ShiftSummaryPage> createState() => _ShiftSummaryPageState();
}

class _ShiftSummaryPageState extends State<ShiftSummaryPage> {
  bool _isLoading = true;
  Map<String, dynamic>? _finalSummaryData;
  String _errorMessage = '';
  String _employeeName = '';
  final formatter = NumberFormat("#,##0.00");

  @override
  void initState() {
    super.initState();
    _finalizeShift();
  }

  Future<void> _finalizeShift() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('user_data');
    if (userDataString == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = "ບໍ່ສາມາດລະບຸຕົວຕົນພະນັກງານໄດ້.";
      });
      return;
    }

    final userData = json.decode(userDataString);
    final shiftId = widget.shiftData['ShiftID'];
    setState(() => _employeeName = userData['UserFname'] ?? 'N/A');

    try {
      final response = await http.put(
        Uri.parse("${basePath().bpath()}/main/shift/close/$shiftId"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'EmployeeID': userData['UID'],
          'EmployeeName': userData['UserFname'],
          'ClosingFloat': widget.closingFloat,
          'Notes': widget.notes,
        }),
      );

      final responseBody = json.decode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          _finalSummaryData = responseBody['summary'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = responseBody['msg'] ?? 'ປິດກະບໍ່ສຳເລັດ';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Error: ${e.toString()}";
      });
    }
  }

  Future<void> _printSummary() async {
    if (_finalSummaryData == null) return;

    // สร้าง instance ของ service และเรียกใช้งาน
    final pdfService = PdfShiftSummaryService(
      summaryData: _finalSummaryData!,
      employeeName: _employeeName,
    );
    await pdfService.saveAndPrintSummary();
  }

  pw.Widget _buildPdfRow(String label, String value, {double? fontSize}) {
    return pw.Padding(
        padding: pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: pw.TextStyle(fontSize: fontSize)),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: fontSize, fontWeight: pw.FontWeight.bold)),
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("ສະຫຼຸບການປິດກະ",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Color(0xFFE45C58),
        automaticallyImplyLeading: false,
        actions: [
          if (_finalSummaryData != null)
            IconButton(
              icon: Icon(Icons.print, color: Colors.white),
              onPressed: _printSummary,
            ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text("ກຳລັງສະຫຼຸບ ແລະ ບັນທຶກຂໍ້ມູນ...")
                ]))
          : _errorMessage.isNotEmpty
              ? Center(
                  child:
                      Text(_errorMessage, style: TextStyle(color: Colors.red)))
              : _buildSummaryContent(),
    );
  }

  Widget _buildSummaryContent() {
    final data = _finalSummaryData!;
    final diff = data['CashDifference'];
    final diffColor =
        diff == 0 ? Colors.grey : (diff > 0 ? Colors.green : Colors.red);

    // --- เพิ่มการดึงชื่อกะ ---
    final shiftName =
        data['ShiftName'] ?? 'ກະທົ່ວໄປ #${data['TemplateID'] ?? ''}';

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 60),
          SizedBox(height: 16),
          Text("ປິດກະສຳເລັດແລ້ວ!",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text("ພະນັກງານ: $_employeeName"),
          Text(
              "ກະ ID: #${data['ShiftID']} ($shiftName)"), // <-- แสดงชื่อกะบนหน้าจอ
          Divider(height: 30, thickness: 1),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildSummaryRow('ຍອດຂາຍລວມທັງໝົດ:',
                      '${formatter.format(data['TotalSales'] ?? 0)} ກີບ'),
                  _buildSummaryRow('ຍອດຂາຍ (ເງິນສົດ):',
                      '${formatter.format(data['TotalCashSales'] ?? 0)} ກີບ'),
                  SizedBox(height: 10),
                  _buildSummaryRow('ເງິນທອນເລີ່ມຕົ້ນ:',
                      '${formatter.format(data['OpeningFloat'])} ກີບ'),
                  _buildSummaryRow('ຍອດເງິນທີ່ຄວນມີໃນລະບົບ:',
                      '${formatter.format(data['ExpectedCash'])} ກີບ'),
                  _buildSummaryRow('ຍອດເງິນທີ່ນັບໄດ້:',
                      '${formatter.format(data['ClosingFloat'])} ກີບ'),
                  Divider(height: 20, thickness: 1),
                  _buildSummaryRow('ຜົນຕ່າງ (ເງິນເກີນ/ຂາດ):',
                      '${formatter.format(diff)} ກີບ',
                      isBold: true, color: diffColor),
                ],
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: Icon(Icons.check),
              label: Text("ອອກ"),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFE45C58),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16)),
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => LoginScreen()),
                  (Route<dynamic> route) => false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value,
      {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 16, color: Colors.grey[700])),
          Text(value,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                  color: color)),
        ],
      ),
    );
  }
}
