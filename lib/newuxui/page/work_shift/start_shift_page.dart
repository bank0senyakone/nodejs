import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lect2/newuxui/DBpath.dart';
import 'package:flutter_lect2/newuxui/page/salepage/Salepage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

// Model สำหรับ Shift Template
class ShiftTemplate {
  final int templateId;
  final String shiftName;
  final TimeOfDay startTime;
  final TimeOfDay endTime;

  ShiftTemplate.fromJson(Map<String, dynamic> json)
      : templateId = json['TemplateID'],
        shiftName = json['ShiftName'],
        startTime = TimeOfDay(
            hour: int.parse(json['StartTime'].split(':')[0]),
            minute: int.parse(json['StartTime'].split(':')[1])),
        endTime = TimeOfDay(
            hour: int.parse(json['EndTime'].split(':')[0]),
            minute: int.parse(json['EndTime'].split(':')[1]));
}

class StartShiftPage extends StatefulWidget {
  const StartShiftPage({Key? key}) : super(key: key);

  @override
  State<StartShiftPage> createState() => _StartShiftPageState();
}

class _StartShiftPageState extends State<StartShiftPage> {
  bool isLoading = true;
  bool isStartingShift = false;
  List<ShiftTemplate> _shiftTemplates = [];
  int? _selectedTemplateId;
  String? _selectedShiftName;
  final TextEditingController _openingFloatController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _fetchShiftTemplates();
  }

  // --- Functions ---

  Future<void> _fetchShiftTemplates() async {
    setState(() => isLoading = true);
    try {
      final response = await http
          .get(Uri.parse('${basePath().bpath()}/main/shift-templates'));
      if (response.statusCode == 200 && mounted) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _shiftTemplates =
              data.map((item) => ShiftTemplate.fromJson(item)).toList();
        });
      } else {
        _showSnackBar('Failed to load shift templates', isError: true);
      }
    } catch (e) {
      _showSnackBar('Error fetching templates: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _startShift() async {
    if (_selectedTemplateId == null) {
      _showSnackBar('ກະລຸນາເລືອກກະທີ່ຕ້ອງການເປີດ', isError: true);
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => isStartingShift = true);

    final prefs = await SharedPreferences.getInstance();
    final userData = json.decode(prefs.getString('user_data')!);

    try {
      final response = await http.post(
        Uri.parse("${basePath().bpath()}/main/shift/start"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'EmployeeID': userData['UID'],
          'EmployeeName': userData['UserFname'],
          'OpeningFloat': double.tryParse(
                  _openingFloatController.text.replaceAll(',', '')) ??
              0.0,
          'TemplateID': _selectedTemplateId,
        }),
      );

      final body = json.decode(response.body);
      if (response.statusCode == 201 && mounted) {
        _showSnackBar(body['msg'] ?? 'ເປີດກະສຳເລັດ!', isError: false);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const SalePage()),
        );
      } else {
        _showSnackBar(body['msg'] ?? 'Error starting shift.', isError: true);
      }
    } catch (e) {
      _showSnackBar('Error: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => isStartingShift = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green));
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
    return DateFormat('HH:mm').format(dt);
  }

  // --- UI Widgets ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text('ເປີດກະການຂາຍ'),
        backgroundColor: Color(0xFFE45C58),
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFFE45C58)))
          : _buildShiftSelectionContent(),
    );
  }

  Widget _buildShiftSelectionContent() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 500),
          child: _selectedTemplateId == null
              ? _buildTemplateSelectionCard()
              : _buildOpeningFloatCard(),
        ),
      ),
    );
  }

  Widget _buildTemplateSelectionCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Icon(Icons.work_history_outlined,
                size: 60, color: Color(0xFFE45C58)),
            SizedBox(height: 16),
            Text(
              "ເລືອກກະທີ່ຕ້ອງການເປີດ",
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text("ກະລຸນາເລືອກກະຂອງທ່ານເພື່ອເລີ່ມການຂາຍ",
                style: TextStyle(color: Colors.grey[600])),
            Divider(height: 30),
            if (_shiftTemplates.isEmpty)
              Text("ບໍ່ພົບຂໍ້ມູນກະ, ກະລຸນາຕິດຕໍ່ຜູ້ດູແລລະບົບ")
            else
              ..._shiftTemplates
                  .map((template) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              minimumSize: Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              side: BorderSide(color: Colors.grey.shade300)),
                          onPressed: () {
                            setState(() {
                              _selectedTemplateId = template.templateId;
                              _selectedShiftName = template.shiftName;
                            });
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(template.shiftName,
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500)),
                              Text(
                                  "${_formatTimeOfDay(template.startTime)} - ${_formatTimeOfDay(template.endTime)}"),
                            ],
                          ),
                        ),
                      ))
                  .toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildOpeningFloatCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Text(
                "ເປີດກະ '$_selectedShiftName'",
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              Divider(height: 30),
              TextFormField(
                controller: _openingFloatController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: "ຈຳນວນເງິນທອນເລີ່ມຕົ້ນ*",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*'))
                ],
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'ກະລຸນາປ້ອນຈຳນວນເງິນ';
                  if (double.tryParse(value) == null) return 'ຮູບແບບບໍ່ຖືກຕ້ອງ';
                  return null;
                },
              ),
              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: isStartingShift ? null : _startShift,
                  icon: isStartingShift
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 3))
                      : Icon(Icons.login),
                  label: Text(isStartingShift
                      ? "ກຳລັງດຳເນີນການ..."
                      : "ยืนยันและเริ่มขาย"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFE45C58),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              SizedBox(height: 12),
              TextButton(
                onPressed: () => setState(() => _selectedTemplateId = null),
                child: Text("<< ກັບໄປເລືອກກະໃໝ່"),
              )
            ],
          ),
        ),
      ),
    );
  }
}
