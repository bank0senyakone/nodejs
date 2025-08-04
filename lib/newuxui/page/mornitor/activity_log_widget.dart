import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lect2/newuxui/DBpath.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

// Data Model (ย้ายมาจากไฟล์ Mornitoring_page.dart)
class ActivityLog {
  final String message;
  final DateTime timestamp;
  final String table;
  final String action;
  final String employeeName;

  ActivityLog.fromJson(Map<String, dynamic> json)
      : message = json['ChangeDetails'] ?? 'N/A',
        timestamp =
            DateTime.tryParse(json['LogTimestamp'] ?? '') ?? DateTime.now(),
        table = json['TargetTable'] ?? 'N/A',
        action = json['ActionType'] ?? 'N/A',
        employeeName = json['EmployeeName'] ?? 'System';
}

// Widget หลักสำหรับแสดงผล Activity Log
class ActivityLogWidget extends StatefulWidget {
  final String queryParams; // รับค่า filter จากหน้าหลัก

  const ActivityLogWidget({Key? key, required this.queryParams})
      : super(key: key);

  @override
  State<ActivityLogWidget> createState() => _ActivityLogWidgetState();
}

class _ActivityLogWidgetState extends State<ActivityLogWidget> {
  final String baseUrl = basePath().bpath();
  List<ActivityLog> logs = [];
  bool isLoading = true;
  String? lastLoadedQuery;
  int _currentPage = 0;
  final int _itemsPerPage = 10;

  @override
  void initState() {
    super.initState();
    // โหลดข้อมูลครั้งแรกเมื่อ Widget ถูกสร้าง
    _fetchLogs(widget.queryParams);
  }

  @override
  void didUpdateWidget(covariant ActivityLogWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // ตรวจสอบถ้า queryParams เปลี่ยนไป ให้โหลดข้อมูลใหม่
    if (widget.queryParams != oldWidget.queryParams) {
      _fetchLogs(widget.queryParams);
    }
  }

  Future<void> _fetchLogs(String query) async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse('$baseUrl/main/logs$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() {
          logs = (json.decode(response.body) as List)
              .map((item) => ActivityLog.fromJson(item))
              .toList();
          _currentPage = 0;
        });
      }
    } catch (e) {
      print('Error fetching logs: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // --- Pagination Logic ---
    final int totalItems = logs.length;
    final int totalPages = (totalItems / _itemsPerPage).ceil();
    final int startIndex = _currentPage * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > totalItems)
        ? totalItems
        : startIndex + _itemsPerPage;
    final List<ActivityLog> pagedLogs =
        (totalItems > 0) ? logs.sublist(startIndex, endIndex) : [];

    return Card(
      // <-- ห่อด้วย Card เพื่อความสวยงาม
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildLogHeader(),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(color: Color(0xFFE45C58)),
              )
            else if (pagedLogs.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.0),
                  child: Text('ບໍ່ມີກິດຈະກຳໃດໆໃນຊ່ວງເວລານີ້.',
                      style: TextStyle(color: Colors.grey, fontSize: 16)),
                ),
              )
            else
              // --- Display Paged Items ---
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pagedLogs.length, // <-- ใช้ pagedLogs
                itemBuilder: (context, index) =>
                    _buildLogItem(pagedLogs[index]), // <-- ใช้ pagedLogs
              ),

            // --- Pagination Controls ---
            if (totalPages > 1)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_ios),
                      onPressed: _currentPage == 0
                          ? null
                          : () {
                              setState(() {
                                _currentPage--;
                              });
                            },
                    ),
                    Text('ໜ້າ ${_currentPage + 1} / $totalPages',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: Icon(Icons.arrow_forward_ios),
                      onPressed: _currentPage >= totalPages - 1
                          ? null
                          : () {
                              setState(() {
                                _currentPage++;
                              });
                            },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogHeader() => Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
        child: Row(
          children: [
            Icon(Icons.history_toggle_off, color: Color(0xFFE45C58), size: 28),
            const SizedBox(width: 12),
            Text('Activity Log',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold, color: Color(0xFFE45C58))),
          ],
        ),
      );

  Widget _buildLogList() {
    if (logs.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 48.0),
            child: Text('ບໍ່ມີກິດຈະກຳໃດໆໃນຊ່ວງເວລານີ້.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
          ),
        ),
      );
    }
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => _buildLogItem(logs[index]),
        childCount: logs.length,
      ),
    );
  }

  Widget _buildLogItem(ActivityLog log) {
    final colors = {
      'CREATE': Colors.green,
      'UPDATE': Colors.orange,
      'DELETE': Colors.red,
      'RETURN': Colors.purple,
      'LOGIN': Colors.blue,
      'SHIFT_START': Colors.teal,
      'SHIFT_END': Colors.indigo
    };
    final icons = {
      'CREATE': Icons.add_circle,
      'UPDATE': Icons.edit,
      'DELETE': Icons.remove_circle,
      'RETURN': Icons.keyboard_return,
      'LOGIN': Icons.login,
      'SHIFT_START': Icons.play_arrow,
      'SHIFT_END': Icons.stop
    };
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: (colors[log.action] ?? Colors.grey).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8)),
                child: Row(children: [
                  Icon(icons[log.action] ?? Icons.info,
                      color: colors[log.action] ?? Colors.grey, size: 16),
                  SizedBox(width: 6),
                  Text(log.action,
                      style: TextStyle(
                          color: colors[log.action] ?? Colors.grey,
                          fontWeight: FontWeight.bold)),
                ]),
              ),
              Text(DateFormat('HH:mm:ss, dd/MM/yy').format(log.timestamp),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ]),
            const SizedBox(height: 10),
            Text(log.message, style: const TextStyle(fontSize: 14)),
            const Divider(height: 20),
            Row(children: [
              Icon(Icons.person_outline, size: 14, color: Colors.grey.shade700),
              const SizedBox(width: 4),
              Text('By: ${log.employeeName}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade800)),
              const Spacer(),
              Icon(Icons.table_chart_outlined,
                  size: 14, color: Colors.grey.shade700),
              const SizedBox(width: 4),
              Text(log.table,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade800)),
            ]),
          ],
        ),
      ),
    );
  }
}
