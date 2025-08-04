import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lect2/newuxui/DBpath.dart';
import 'package:flutter_lect2/newuxui/page/order/createorder.dart';
import 'package:flutter_lect2/newuxui/widget/app_drawer.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class OrderManagementPage extends StatefulWidget {
  const OrderManagementPage({Key? key}) : super(key: key);

  @override
  _OrderManagementPageState createState() => _OrderManagementPageState();
}

class _OrderManagementPageState extends State<OrderManagementPage> {
  final String _baseUrl = basePath().bpath();
  List<dynamic> _orders = [];
  List<dynamic> _filteredOrders = [];
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();

  // Filter states
  DateTime? startDate, endDate;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/main/order'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> ordersData = json.decode(response.body);
        setState(() {
          _orders = ordersData;
          _filterOrders(); // Apply current filters after fetching
        });
      } else {
        final errorData = json.decode(response.body);
        _showMessage(
            'ໂຫຼດຄຳສັ່ງຊື້ບໍ່ສຳເລັດ: ${errorData['msg'] ?? 'Unknown error'}',
            isError: true);
      }
    } catch (e) {
      _showMessage('ການເຊື່ອມຕໍ່ຜິດພາດ: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterOrders() {
    setState(() {
      _filteredOrders = _orders.where((order) {
        final searchMatch = _searchController.text.isEmpty ||
            (order['SupplierName']
                    ?.toString()
                    .toLowerCase()
                    .contains(_searchController.text.toLowerCase()) ??
                false) ||
            (order['OrderID']?.toString().contains(_searchController.text) ??
                false);

        bool dateMatch = true;
        if (startDate != null && endDate != null) {
          try {
            DateTime orderDate = DateTime.parse(order['OrderDate']);
            dateMatch = !orderDate.isBefore(startDate!) &&
                !orderDate.isAfter(endDate!
                    .add(const Duration(days: 1))
                    .subtract(const Duration(microseconds: 1)));
          } catch (e) {
            dateMatch = false;
          }
        }
        return searchMatch && dateMatch;
      }).toList();
    });
  }

  Future<void> _showOrderDetails(Map<String, dynamic> order) async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/main/order/${order['OrderID']}'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);

        // Extract header and details from the response
        final Map<String, dynamic> orderHeader = responseData['header'];
        final List<dynamic> orderDetails = responseData['details'];

        if (mounted) setState(() => _isLoading = false);
        _showOrderDetailsDialog(orderHeader, orderDetails);
      } else {
        final errorData = json.decode(response.body);
        _showMessage(
            'ດຶງຂໍ້ມູນລາຍລະອຽດຜິດພາດ: ${errorData['msg'] ?? 'Unknown error'}',
            isError: true);
      }
    } catch (e) {
      _showMessage('ດຶງຂໍ້ມູນລາຍລະອຽດຜິດພາດ: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showOrderDetailsDialog(
      Map<String, dynamic> order, List<dynamic> details) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.8,
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with close button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('ລາຍລະອຽດຄຳສັ່ງຊື້',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFE45C58))),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Scrollable content
              Expanded(
                child: ListView(
                  children: [
                    // Order Information Card
                    _buildInfoCard('ຂໍ້ມູນຄຳສັ່ງຊື້', [
                      _InfoRow('ID ຄຳສັ່ງ:', order['OrderID'].toString()),
                      _InfoRow('ວັນທີ:', _formatDate(order['OrderDate'])),
                      _InfoRow('ເວລາ:', order['OrderTime'] ?? 'N/A'),
                      _InfoRow('ຜູ້ສ້າງ:',
                          '${order['UserFname'] ?? ''} ${order['UserLname'] ?? ''}'),
                    ]),

                    SizedBox(height: 16),

                    // Supplier Information Card
                    _buildInfoCard('ຂໍ້ມູນຜູ້ສະໜອງ', [
                      _InfoRow('ຜູ້ສະໜອງ:', order['SupplierName'] ?? 'N/A'),
                      _InfoRow('ຜູ້ຕິດຕໍ່:', order['ContactPerson'] ?? 'N/A'),
                      _InfoRow('ເບີໂທ:', order['Phone'] ?? 'N/A'),
                      _InfoRow('Email:', order['Email'] ?? 'N/A'),
                    ]),

                    SizedBox(height: 16),

                    // Additional Information Card
                    _buildInfoCard('ຂໍ້ມູນເພີ່ມເຕີມ', [
                      _InfoRow('ໝາຍເຫດ:', order['Notes'] ?? 'N/A'),
                      _InfoRow(
                          'ລວມທັງໝົດ:', _formatCurrency(order['TotalCost'])),
                      _InfoRow(
                          'ຈຳນວນລາຍການ:', '${order['TotalItems'] ?? 0} ລາຍການ'),
                      _InfoRow('ລວມຈາກລາຍການ:',
                          _formatCurrency(order['ActualTotal'])),
                    ]),

                    SizedBox(height: 16),

                    // Products List
                    _buildProductsList(details),
                  ],
                ),
              ),

              // Bottom button
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('ປິດ'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) => Card(
        elevation: 2,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE45C58))),
              SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      );

  Widget _InfoRow(String label, String value) => Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 100,
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w500, color: Colors.grey[600])),
            ),
            Expanded(
              child: Text(value, style: TextStyle(fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      );

  Widget _buildProductsList(List<dynamic> details) {
    if (details.isEmpty) {
      return Card(
        elevation: 2,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Text('ລາຍການສິນຄ້າ',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE45C58))),
              SizedBox(height: 16),
              Text('ບໍ່ມີລາຍການສິນຄ້າ',
                  style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Products header
        Text('ລາຍການສິນຄ້າ',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFFE45C58))),
        SizedBox(height: 8),

        // Product cards
        ...details.map((detail) => _buildProductCard(detail)).toList(),

        SizedBox(height: 16),

        // Total summary card
        Card(
          elevation: 2,
          color: Colors.grey[50],
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('ລວມທັງໝົດ:',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(_formatCurrency(_calculateTotal(details)),
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE45C58))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  double _calculateTotal(List<dynamic> details) {
    return details.fold(0.0, (sum, detail) {
      return sum +
          (double.tryParse(detail['TotalCost']?.toString() ?? '0') ?? 0.0);
    });
  }

  Widget _buildProductCard(Map<String, dynamic> detail) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product name
            Text(detail['ProductName'] ?? 'Unknown Product',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFFE45C58))),
            SizedBox(height: 12),

            // Product details in rows
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoRow('ຈຳນວນ:',
                          '${detail['OrderQuantity']} ${detail['ProductUnit'] ?? ''}'),
                      _InfoRow('ລາຄາຕໍ່ຫນ່ວຍ:',
                          _formatCurrency(detail['ImportPrice'])),
                      _InfoRow('ໝາຍເຫດ:', detail['Notes'] ?? 'N/A'),
                    ],
                  ),
                ),
                SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('ລວມ',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[600])),
                    Text(_formatCurrency(detail['TotalCost']),
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFE45C58))),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(start: startDate!, end: endDate!)
          : null,
    );

    if (picked != null) {
      setState(() {
        startDate = picked.start;
        endDate = picked.end;
        _filterOrders();
      });
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      startDate = null;
      endDate = null;
      _filterOrders();
    });
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'N/A';
    try {
      return DateFormat('MM/dd/yyyy').format(DateTime.parse(dateStr));
    } catch (e) {
      return dateStr;
    }
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return '0 ກີບ';
    double value = double.tryParse(amount.toString()) ?? 0.0;
    return '${NumberFormat('#,##0').format(value)} ກີບ';
  }

  Widget _buildSearchAndFilter() {
    return Container(
      color: Colors.grey[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: (value) => _filterOrders(),
              decoration: InputDecoration(
                hintText: "ຄົ້ນຫາຕາມຜູ້ສະໜອງ, ID, ຫຼື ເລກໃບເກັບເງິນ...",
                prefixIcon: Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectDateRange,
                    icon: Icon(Icons.date_range),
                    label: Text(startDate != null && endDate != null
                        ? '${_formatDate(startDate.toString())} - ${_formatDate(endDate.toString())}'
                        : 'ເລືອກວັນທີ'),
                    style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 16)),
                  ),
                ),
                SizedBox(width: 8),
                if (startDate != null || _searchController.text.isNotEmpty)
                  OutlinedButton.icon(
                    icon: Icon(Icons.clear, color: Colors.red),
                    label: Text('ລ້າງ'),
                    onPressed: _clearFilters,
                    style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 16)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() => Center(
          child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text("ບໍ່ພົບເຫັນຄຳສັ່ງຊື້",
              style: TextStyle(fontSize: 18, color: Colors.grey[600])),
          Text("ລອງແກ້ໄຂການຄົ້ນຫາ ຫຼື ສ້າງຄຳສັ່ງຊື້ໃໝ່",
              style: TextStyle(fontSize: 14, color: Colors.grey[500])),
        ],
      ));

  Widget _buildOrderCard(Map<String, dynamic> order) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: InkWell(
        onTap: () => _showOrderDetails(order),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ຄຳສັ່ງຊື້ #${order['OrderID']}',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFE45C58))),
                        SizedBox(height: 4),
                        Text(order['SupplierName'] ?? 'Unknown Supplier',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[700])),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shopping_cart,
                                color: Colors.blue, size: 16),
                            SizedBox(width: 4),
                            Text('ຄຳສັ່ງຊື້',
                                style: TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                          '${order['UserFname'] ?? ''} ${order['UserLname'] ?? ''}',
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey[600])),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: _InfoChip(Icons.calendar_today,
                          _formatDate(order['OrderDate']))),
                  Expanded(
                      child: _InfoChip(Icons.inventory,
                          '${order['TotalItems'] ?? 0} ລາຍການ')),
                  Expanded(
                      child: _InfoChip(Icons.attach_money,
                          _formatCurrency(order['TotalCost']))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _InfoChip(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          SizedBox(width: 4),
          Expanded(
              child: Text(text,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  overflow: TextOverflow.ellipsis)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'ຈັດການຄຳສັ່ງຊື້',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Color(0xFFE45C58),
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadOrders,
          ),
        ],
      ),
      drawer: AppDrawer(),
      body: Column(
        children: [
          _buildSearchAndFilter(),
          if (_orders.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.white,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('ທັງໝົດ: ${_orders.length} ຄຳສັ່ງຊື້',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  if (_filteredOrders.length != _orders.length)
                    Text('ສະແດງ: ${_filteredOrders.length} ຄຳສັ່ງຊື້',
                        style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _filteredOrders.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadOrders,
                        child: ListView.builder(
                          padding: EdgeInsets.all(8),
                          itemCount: _filteredOrders.length,
                          itemBuilder: (context, index) =>
                              _buildOrderCard(_filteredOrders[index]),
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(context,
              MaterialPageRoute(builder: (context) => CreateOrderPage()));
          if (result == true) _loadOrders();
        },
        icon: Icon(Icons.add, color: Colors.white),
        label: Text('ຄຳສັ່ງຊື້ໃໝ່', style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFFE45C58),
      ),
    );
  }
}
