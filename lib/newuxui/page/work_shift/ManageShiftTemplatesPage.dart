import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lect2/newuxui/DBpath.dart';
import 'package:flutter_lect2/newuxui/widget/app_drawer.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

// Data Model for Shift Templates
class ShiftTemplate {
  final int templateId;
  final String shiftName;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final bool isActive;

  ShiftTemplate({
    required this.templateId,
    required this.shiftName,
    required this.startTime,
    required this.endTime,
    required this.isActive,
  });

  factory ShiftTemplate.fromJson(Map<String, dynamic> json) {
    TimeOfDay parseTime(String timeStr) {
      final parts = timeStr.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }

    return ShiftTemplate(
      templateId: json['TemplateID'] ?? 0,
      shiftName: json['ShiftName'] ?? 'N/A',
      startTime: parseTime(json['StartTime'] ?? '00:00:00'),
      endTime: parseTime(json['EndTime'] ?? '00:00:00'),
      isActive: json['IsActive'] == 1,
    );
  }
}

class ManageShiftTemplatesPage extends StatefulWidget {
  const ManageShiftTemplatesPage({Key? key}) : super(key: key);

  @override
  State<ManageShiftTemplatesPage> createState() =>
      _ManageShiftTemplatesPageState();
}

class _ManageShiftTemplatesPageState extends State<ManageShiftTemplatesPage> {
  final String baseUrl = basePath().bpath();
  bool isLoading = true;
  List<ShiftTemplate> templates = [];

  @override
  void initState() {
    super.initState();
    _fetchTemplates();
  }

  Future<void> _fetchTemplates() async {
    setState(() => isLoading = true);
    try {
      final response =
          await http.get(Uri.parse('$baseUrl/main/shift-templates'));
      if (response.statusCode == 200 && mounted) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          templates = data.map((item) => ShiftTemplate.fromJson(item)).toList();
        });
      } else {
        _showSnackBar('Failed to load shift templates', isError: true);
      }
    } catch (e) {
      _showSnackBar('Error: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
    return DateFormat('HH:mm').format(dt);
  }

  Future<void> _showTemplateDialog({ShiftTemplate? template}) async {
    final formKey = GlobalKey<FormState>();
    final nameController =
        TextEditingController(text: template?.shiftName ?? '');
    TimeOfDay? startTime = template?.startTime;
    TimeOfDay? endTime = template?.endTime;
    bool isActive = template?.isActive ?? true;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(template == null ? 'ເພີ່ມກະໃໝ່' : 'ແກ້ໄຂກະ'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: InputDecoration(
                            labelText: 'ຊື່ກະ (ຕົວຢ່າງ: ກະເຊົ້າ)'),
                        validator: (value) =>
                            value!.isEmpty ? 'ກະລຸນາປ້ອນຊື່ກະ' : null,
                      ),
                      SizedBox(height: 16),
                      ListTile(
                        leading: Icon(Icons.timer_outlined),
                        title: Text(
                            'ເວລາເລີ່ມ: ${startTime != null ? _formatTimeOfDay(startTime!) : 'ກະລຸນາເລືອກ'}'),
                        onTap: () async {
                          final pickedTime = await showTimePicker(
                            context: context,
                            initialTime:
                                startTime ?? TimeOfDay(hour: 8, minute: 0),
                          );
                          if (pickedTime != null) {
                            setDialogState(() => startTime = pickedTime);
                          }
                        },
                      ),
                      ListTile(
                        leading: Icon(Icons.timer_off_outlined),
                        title: Text(
                            'ເວລາສິ້ນສຸດ: ${endTime != null ? _formatTimeOfDay(endTime!) : 'ກະລຸນາເລືອກ'}'),
                        onTap: () async {
                          final pickedTime = await showTimePicker(
                            context: context,
                            initialTime:
                                endTime ?? TimeOfDay(hour: 16, minute: 0),
                          );
                          if (pickedTime != null) {
                            setDialogState(() => endTime = pickedTime);
                          }
                        },
                      ),
                      SwitchListTile(
                        title: Text('ເປີດໃຊ້ງານ'),
                        value: isActive,
                        onChanged: (val) =>
                            setDialogState(() => isActive = val),
                        activeColor: Color(0xFFE45C58),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('ຍົກເລີກ')),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate() &&
                        startTime != null &&
                        endTime != null) {
                      final data = {
                        'ShiftName': nameController.text,
                        'StartTime':
                            '${startTime!.hour.toString().padLeft(2, '0')}:${startTime!.minute.toString().padLeft(2, '0')}:00',
                        'EndTime':
                            '${endTime!.hour.toString().padLeft(2, '0')}:${endTime!.minute.toString().padLeft(2, '0')}:00',
                        'IsActive': isActive,
                      };

                      try {
                        http.Response response;
                        if (template == null) {
                          // Create new
                          response = await http.post(
                            Uri.parse('$baseUrl/main/shift-templates'),
                            headers: {'Content-Type': 'application/json'},
                            body: json.encode(data),
                          );
                        } else {
                          // Update existing
                          response = await http.put(
                            Uri.parse(
                                '$baseUrl/main/shift-templates/${template.templateId}'),
                            headers: {'Content-Type': 'application/json'},
                            body: json.encode(data),
                          );
                        }

                        final body = json.decode(response.body);
                        if (response.statusCode == 201 ||
                            response.statusCode == 200) {
                          _showSnackBar(body['msg'] ?? 'ສຳເລັດ');
                          _fetchTemplates();
                          Navigator.of(context).pop();
                        } else {
                          _showSnackBar(body['msg'] ?? 'Error', isError: true);
                        }
                      } catch (e) {
                        _showSnackBar('Error: ${e.toString()}', isError: true);
                      }
                    } else {
                      _showSnackBar('ກະລຸນາເລືອກເວລາເລີ່ມ ແລະ ເວລາສິ້ນສຸດ',
                          isError: true);
                    }
                  },
                  child: Text(template == null ? 'ເພີ່ມ' : 'ບັນທຶກ'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFFE45C58),
                      foregroundColor: Colors.white),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('ຈັດການກະເຮັດວຽກ'),
        backgroundColor: Color(0xFFE45C58),
        foregroundColor: Colors.white,
      ),
      drawer: AppDrawer(),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFFE45C58)))
          : RefreshIndicator(
              onRefresh: _fetchTemplates,
              child: ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: templates.length,
                itemBuilder: (context, index) {
                  final template = templates[index];
                  return Card(
                    margin:
                        const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                    child: ListTile(
                      leading: Icon(
                        template.isActive ? Icons.check_circle : Icons.cancel,
                        color: template.isActive ? Colors.green : Colors.grey,
                      ),
                      title: Text(template.shiftName,
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          '${_formatTimeOfDay(template.startTime)} - ${_formatTimeOfDay(template.endTime)}'),
                      trailing: IconButton(
                        icon:
                            Icon(Icons.edit_outlined, color: Color(0xFFE45C58)),
                        onPressed: () =>
                            _showTemplateDialog(template: template),
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTemplateDialog(),
        child: Icon(Icons.add, color: Colors.white),
        backgroundColor: Color(0xFFE45C58),
        tooltip: 'ເພີ່ມກະໃໝ່',
      ),
    );
  }
}
