import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lect2/newuxui/page/salepage/Salepage.dart';
import 'package:flutter_lect2/newuxui/page/work_shift/ShiftSummaryPage.dart';
import 'package:intl/intl.dart';

class CloseShiftPage extends StatefulWidget {
  final Map<String, dynamic> shiftData;
  const CloseShiftPage({Key? key, required this.shiftData}) : super(key: key);

  @override
  State<CloseShiftPage> createState() => _CloseShiftPageState();
}

class _CloseShiftPageState extends State<CloseShiftPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _closingFloatController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final formatter = NumberFormat("#,##0");

  void _navigateToSummaryPage() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => ShiftSummaryPage(
          shiftData: widget.shiftData,
          closingFloat: double.tryParse(
                  _closingFloatController.text.replaceAll(',', '')) ??
              0.0,
          notes: _notesController.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final openingFloat =
        double.tryParse(widget.shiftData['OpeningFloat'].toString()) ?? 0.0;

    return Scaffold(
      backgroundColor: Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text('ປິດກະການຂາຍ'),
        backgroundColor: Color(0xFFE45C58),
        foregroundColor: Colors.white,
        leading: IconButton(
          // <-- 1. เพิ่มปุ่มย้อนกลับ
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const SalePage()),
          ),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 500),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_clock_outlined,
                          size: 60, color: Color(0xFFE45C58)),
                      SizedBox(height: 16),
                      Text(
                        'ສະຫຼຸບຍອດຂາຍກະ #${widget.shiftData['ShiftID']}',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Divider(height: 30),
                      _buildInfoRow('ເງິນທອນເລີ່ມຕົ້ນ:',
                          '${formatter.format(openingFloat)} ກີບ'),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _closingFloatController,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: "ຈຳນວນເງິນທີ່ນັບໄດ້ໃນລິ້ນຊັກ*",
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          prefixIcon: Icon(Icons.calculate_outlined),
                        ),
                        keyboardType:
                            TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d+\.?\d*'))
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty)
                            return 'ກະລຸນາປ້ອນຈຳນວນເງິນ';
                          if (double.tryParse(value) == null)
                            return 'ຮູບແບບໂຕເລກບໍ່ຖືກຕ້ອງ';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notesController,
                        decoration: InputDecoration(
                          labelText: "ໝາຍເຫດ (ຖ້າມີ)",
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          prefixIcon: Icon(Icons.note_alt_outlined),
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed:
                              _navigateToSummaryPage, // <-- 2. เปลี่ยน Action
                          icon: Icon(Icons.arrow_forward_ios),
                          label: Text(
                              "ສະຫຼຸບ ແລະ ປິດກະ"), // <-- 3. เปลี่ยนข้อความปุ่ม
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFFE45C58),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 16, color: Colors.grey[700])),
          Text(value,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
