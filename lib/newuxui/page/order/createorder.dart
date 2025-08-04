import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lect2/newuxui/DBpath.dart';
// import 'package:flutter_lect2/newuxui/page/ImportNorder/Order.dart';
import 'package:flutter_lect2/newuxui/page/order/Order.dart';
import 'package:flutter_lect2/newuxui/services/order_bill_pdf.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CreateOrderPage extends StatefulWidget {
  const CreateOrderPage({super.key});

  @override
  State<CreateOrderPage> createState() => _CreateOrderPageState();
}

class _CreateOrderPageState extends State<CreateOrderPage> {
  final String baseurl = basePath().bpath();
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _supplierNameController = TextEditingController();
  final _supplierContactController = TextEditingController();
  final _notesController = TextEditingController();
  final _supplierSearchController = TextEditingController();
  final Map<int, TextEditingController> _productControllers = {};

  // Data
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _orderItems = [];
  List<Map<String, dynamic>> _filteredSuppliers = [];
  Map<String, dynamic>? _selectedSupplier;
  final Map<int, List<Map<String, dynamic>>> _filteredProducts = {};

  // States
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _showSupplierSuggestions = false;
  final Map<int, bool> _showProductSuggestions = {};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      await Future.wait([_loadProducts(), _loadSuppliers()]);
    } catch (e) {
      _showMessage("Error loading data: ${e.toString()}", isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadProducts() async {
    final response = await http.get(Uri.parse("$baseurl/main/product"));
    if (response.statusCode == 200) {
      _products = List<Map<String, dynamic>>.from(json.decode(response.body));
    } else {
      throw Exception('Failed to load products');
    }
  }

  Future<void> _loadSuppliers() async {
    final response = await http.get(Uri.parse("$baseurl/main/supplier"));
    if (response.statusCode == 200) {
      _suppliers = List<Map<String, dynamic>>.from(json.decode(response.body));
    } else {
      throw Exception('Failed to load suppliers');
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: Duration(seconds: isError ? 4 : 3),
      ),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(Duration(days: 30)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  void _onSupplierSearch(String searchTerm) {
    setState(() {
      if (searchTerm.trim().isEmpty) {
        _filteredSuppliers = [];
        _showSupplierSuggestions = false;
        _clearSupplierSelection();
      } else {
        _filteredSuppliers = _suppliers.where((supplier) {
          return supplier['SupplierName'].toString().toLowerCase().contains(
            searchTerm.toLowerCase(),
          );
        }).toList();
        _showSupplierSuggestions = true;
      }
    });
  }

  Future<void> _loadProductsBySupplier(String supplierID) async {
    try {
      final response = await http.get(
        Uri.parse("$baseurl/main/product/supplier/$supplierID"),
      );
      if (response.statusCode == 200) {
        final supplierProducts = List<Map<String, dynamic>>.from(
          json.decode(response.body),
        );
        setState(() {
          _products = supplierProducts;
        });
      } else {
        throw Exception('Failed to load products for supplier');
      }
    } catch (e) {
      _showMessage(
        "Error loading supplier products: ${e.toString()}",
        isError: true,
      );
    }
  }

  void _selectSupplier(Map<String, dynamic> supplier) async {
    setState(() {
      _supplierSearchController.text = supplier['SupplierName'];
      _supplierNameController.text = supplier['SupplierName'];
      _supplierContactController.text = supplier['Phone'] ?? '';
      _showSupplierSuggestions = false;
      _selectedSupplier = supplier;

      _orderItems.clear();
      _productControllers.values.forEach((controller) => controller.dispose());
      _productControllers.clear();
      _filteredProducts.clear();
      _showProductSuggestions.clear();
    });

    if (supplier['SupplierID'] != null) {
      await _loadProductsBySupplier(supplier['SupplierID'].toString());
    }

    FocusScope.of(context).unfocus();
  }

  void _clearSupplierSelection() {
    setState(() {
      _supplierSearchController.clear();
      _supplierNameController.clear();
      _supplierContactController.clear();
      _showSupplierSuggestions = false;
      _selectedSupplier = null;

      _orderItems.clear();
      _productControllers.values.forEach((controller) => controller.dispose());
      _productControllers.clear();
      _filteredProducts.clear();
      _showProductSuggestions.clear();
    });
  }

  void _addOrderItem() {
    if (_selectedSupplier == null) {
      _showMessage("ກະລຸນາເລືອກຜູ້ສະໜອງກ່ອນເພີ່ມລາຍການສິນຄ້າ", isError: true);
      return;
    }

    if (_products.isEmpty) {
      _showMessage("No products found for this supplier.", isError: true);
      return;
    }

    setState(() {
      _orderItems.add({
        'ProductID': '',
        'ProductName': '',
        'OrderQuantity': '',
        'ImportPrice': '',
        'TotalCost': 0.0,
        'CurrentStock': 0,
      });
    });
  }

  void _removeOrderItem(int index) {
    if (_orderItems.length > 1) {
      setState(() {
        _orderItems.removeAt(index);
        _productControllers[index]?.dispose();
        _productControllers.remove(index);
        _filteredProducts.remove(index);
        _showProductSuggestions.remove(index);
      });
    } else {
      _orderItems.removeAt(index);
      _productControllers[index]?.dispose();
      _productControllers.remove(index);
      _filteredProducts.remove(index);
      _showProductSuggestions.remove(index);
    }
  }

  void _updateOrderItem(int index, String field, dynamic value) {
    setState(() {
      _orderItems[index][field] = value;

      if (field == 'ProductID' && value.isNotEmpty) {
        final product = _products.firstWhere(
          (p) => p['ProductID'] == value,
          orElse: () => {},
        );
        if (product.isNotEmpty) {
          _orderItems[index]['ProductName'] = product['ProductName'] ?? '';
          _orderItems[index]['CurrentStock'] = product['Quantity'] ?? 0;
        }
      }

      if (field == 'OrderQuantity' || field == 'ImportPrice') {
        _calculateItemTotal(index);
      }
    });
  }

  void _calculateItemTotal(int index) {
    final item = _orderItems[index];
    final quantity = double.tryParse(item['OrderQuantity'].toString()) ?? 0.0;
    final price = double.tryParse(item['ImportPrice'].toString()) ?? 0.0;
    setState(() => _orderItems[index]['TotalCost'] = quantity * price);
  }

  double _calculateGrandTotal() {
    return _orderItems.fold(
      0.0,
      (sum, item) => sum + (item['TotalCost'] ?? 0.0),
    );
  }

  int _calculateTotalItems() {
    return _orderItems.fold(0, (sum, item) {
      return sum + (int.tryParse(item['OrderQuantity'].toString()) ?? 0);
    });
  }

  String? _validateForm() {
    if (_supplierNameController.text.trim().isEmpty)
      return "Supplier name is required";
    if (_orderItems.isEmpty) return "At least one order item is required";

    for (int i = 0; i < _orderItems.length; i++) {
      final item = _orderItems[i];
      if (item['ProductID'].toString().trim().isEmpty)
        return "Product selection is required for item ${i + 1}";

      final quantity = int.tryParse(item['OrderQuantity'].toString());
      if (quantity == null || quantity <= 0)
        return "Valid quantity is required for item ${i + 1}";

      final price = double.tryParse(item['ImportPrice'].toString());
      if (price == null || price < 0)
        return "Valid price is required for item ${i + 1}";
    }

    final productIds = _orderItems.map((item) => item['ProductID']).toList();
    if (productIds.length != productIds.toSet().length)
      return "Duplicate products are not allowed";

    return null;
  }

  /// FIXED: This `_submitOrder` method sends all data in a single API call.
  Future<void> _submitOrder() async {
    final validationError = _validateForm();
    if (validationError != null) {
      _showMessage(validationError, isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      if (userDataString == null) {
        _showMessage("User data not found. Please login again.", isError: true);
        setState(() => _isSubmitting = false);
        return;
      }

      final userData = json.decode(userDataString);
      final employeeID = userData['UID'];
      final employeeName = userData['UserFname'];

      // Prepare order items with correct data types
      final List<Map<String, dynamic>> orderItemsPayload = _orderItems.map((
        item,
      ) {
        return {
          'ProductID': item['ProductID'],
          'OrderQuantity': int.tryParse(item['OrderQuantity'].toString()) ?? 0,
          'ImportPrice': double.tryParse(item['ImportPrice'].toString()) ?? 0.0,
          'TotalCost': item['TotalCost'] ?? 0.0,
        };
      }).toList();

      // Consolidate all data into one object
      final orderData = {
        'OrderDate': DateFormat('yyyy-MM-dd').format(_selectedDate),
        'OrderTime':
            '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}:00',
        'TotalItems': _calculateTotalItems(),
        'TotalAmount': _calculateGrandTotal(),
        'SupplierName': _supplierNameController.text.trim(),
        'SupplierContact': _supplierContactController.text.trim(),
        'Note': _notesController.text.trim(),
        'CreateBy': employeeID,
        'OrderItems': orderItemsPayload, // <-- Embed the list of items
      };

      // Send a single request to the backend
      final response = await http.post(
        Uri.parse("$baseurl/main/order"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(orderData),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final orderId = responseData['OrderID'];
        _showMessage("Order created successfully! ID: $orderId");

        // Pass the original _orderItems list to the PDF dialog
        _showPDFDialog(orderId, _orderItems, employeeName);
      } else {
        final errorData = json.decode(response.body);
        _showMessage(
          errorData['msg'] ??
              'Failed to create order. Please check the server logs.',
          isError: true,
        );
      }
    } catch (e) {
      _showMessage("An error occurred: ${e.toString()}", isError: true);
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  void _showPDFDialog(
    int orderId,
    List<Map<String, dynamic>> orderItems,
    String employeeName,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('ສຳເລັດແລ້ວ!'),
        content: Text('ການສັ່ງຊື້ຖືກສ້າງສຳເລັດແລ້ວ\nທ່ານຕ້ອງການສ້າງໃບ PDF ບໍ?'),
        actions: [
          TextButton(
            onPressed: () => _navigateToOrderManagement(),
            child: Text('ບໍ່ຕ້ອງການ'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _generatePDF(orderId, orderItems, employeeName);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFE45C58),
              foregroundColor: Colors.white,
            ),
            child: Text('ສ້າງ PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _generatePDF(
    int orderId,
    List<Map<String, dynamic>> orderItems,
    String employeeName,
  ) async {
    try {
      final pdfData = {
        'OrderID': orderId,
        'OrderDate': DateFormat('dd/MM/yyyy').format(_selectedDate),
        'OrderTime': _selectedTime.format(context),
        'SupplierName': _supplierNameController.text.trim(),
        'SupplierContact': _supplierContactController.text.trim(),
        'Notes': _notesController.text.trim(),
        'EmployeeName': employeeName,
        'TotalItems': _calculateTotalItems(),
        'TotalAmount': _calculateGrandTotal(),
        'OrderItems': orderItems
            .map(
              (item) => {
                'ProductName': item['ProductName'],
                'OrderQuantity':
                    int.tryParse(item['OrderQuantity'].toString()) ?? 0,
                'ImportPrice':
                    double.tryParse(item['ImportPrice'].toString()) ?? 0.0,
                'TotalCost': item['TotalCost'],
              },
            )
            .toList(),
      };

      final pdfService = PdfPurchaseOrderService(orderData: pdfData);
      await pdfService.saveAndPrintPurchaseOrder();
      _showMessage("PDF ສ້າງສຳເລັດແລ້ວ!");
    } catch (e) {
      _showMessage("Error generating PDF: ${e.toString()}", isError: true);
    }
    _navigateToOrderManagement();
  }

  Future<void> _previewPDF() async {
    final validationError = _validateForm();
    if (validationError != null) {
      _showMessage(validationError, isError: true);
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      if (userDataString == null) {
        _showMessage("User data not found. Please login again.", isError: true);
        return;
      }

      final userData = json.decode(userDataString);
      final employeeName = userData['UserFname'];

      final previewData = {
        'OrderID': 'PREVIEW',
        'OrderDate': DateFormat('dd/MM/yyyy').format(_selectedDate),
        'OrderTime': _selectedTime.format(context),
        'SupplierName': _supplierNameController.text.trim(),
        'SupplierContact': _supplierContactController.text.trim(),
        'Notes': _notesController.text.trim(),
        'EmployeeName': employeeName,
        'TotalItems': _calculateTotalItems(),
        'TotalAmount': _calculateGrandTotal(),
        'OrderItems': _orderItems
            .map(
              (item) => {
                'ProductName': item['ProductName'],
                'OrderQuantity': int.parse(item['OrderQuantity'].toString()),
                'ImportPrice': double.parse(item['ImportPrice'].toString()),
                'TotalCost': item['TotalCost'],
              },
            )
            .toList(),
      };

      final pdfService = PdfPurchaseOrderService(orderData: previewData);
      await pdfService.saveAndPrintPurchaseOrder();
      _showMessage("PDF preview generated successfully!");
    } catch (e) {
      _showMessage(
        "Error generating PDF preview: ${e.toString()}",
        isError: true,
      );
    }
  }

  void _navigateToOrderManagement() {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const OrderManagementPage()),
    );
  }

  TextEditingController _getProductController(int index) {
    return _productControllers.putIfAbsent(
      index,
      () => TextEditingController(),
    );
  }

  void _onProductSearch(int index, String searchTerm) {
    setState(() {
      if (searchTerm.trim().isEmpty) {
        _filteredProducts[index] = [];
        _showProductSuggestions[index] = false;
        _updateOrderItem(index, 'ProductID', '');
        _updateOrderItem(index, 'ProductName', '');
        _updateOrderItem(index, 'CurrentStock', 0);
      } else {
        List<Map<String, dynamic>> availableProducts = _products;

        if (_selectedSupplier != null &&
            _selectedSupplier!['SupplierID'] != null) {
          availableProducts = _products.where((product) {
            return product['Supplier'] == _selectedSupplier!['SupplierID'];
          }).toList();
        }

        _filteredProducts[index] = availableProducts.where((product) {
          final productId = product['ProductID'].toString().toLowerCase();
          final productName = product['ProductName'].toString().toLowerCase();
          final search = searchTerm.toLowerCase();
          return productId.contains(search) || productName.contains(search);
        }).toList();

        _showProductSuggestions[index] = true;
      }
    });
  }

  void _selectProduct(int index, Map<String, dynamic> product) {
    setState(() {
      _getProductController(index).text =
          '${product['ProductID']} - ${product['ProductName']}';
      _updateOrderItem(index, 'ProductID', product['ProductID']);
      _updateOrderItem(index, 'ProductName', product['ProductName']);
      _updateOrderItem(index, 'CurrentStock', product['Quantity'] ?? 0);
      _showProductSuggestions[index] = false;
    });
    FocusScope.of(context).unfocus();
  }

  @override
  void dispose() {
    _supplierNameController.dispose();
    _supplierContactController.dispose();
    _supplierSearchController.dispose();
    _notesController.dispose();
    _productControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('ສ້າງການສັ່ງຊື້'),
        backgroundColor: Color(0xFFE45C58),
        foregroundColor: Colors.white,
        actions: [
          if (!_isSubmitting) ...[
            IconButton(icon: Icon(Icons.save), onPressed: _submitOrder),
            if (_orderItems.isNotEmpty)
              IconButton(
                icon: Icon(Icons.picture_as_pdf),
                onPressed: _previewPDF,
              ),
          ],
        ],
      ),
      body: GestureDetector(
        onTap: () => setState(() {
          _showProductSuggestions.updateAll((key, value) => false);
          _showSupplierSuggestions = false;
        }),
        child: _isLoading
            ? Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _buildSection(
                              'ຂໍ້ມູນການສັ່ງຊື້',
                              _buildDateTimeRow(),
                            ),
                            _buildSection(
                              'ຂໍ້ມູນຜູ້ສະໜອງ',
                              _buildSupplierSection(),
                            ),
                            _buildSection(
                              'ລາຍການສັ່ງຊື້',
                              _buildOrderItemsSection(),
                            ),
                            _buildSummarySection(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addOrderItem,
        icon: Icon(Icons.add, color: Colors.white),
        label: Text('ເພີ່ມລາຍການ', style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFFE45C58),
      ),
    );
  }

  Widget _buildSection(String title, Widget content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFFE45C58),
          ),
        ),
        SizedBox(height: 12),
        content,
        SizedBox(height: 24),
      ],
    );
  }

  Widget _buildDateTimeRow() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(child: _buildDateTimePicker(true)),
            SizedBox(width: 12),
            Expanded(child: _buildDateTimePicker(false)),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTimePicker(bool isDate) {
    return InkWell(
      onTap: isDate ? _selectDate : _selectTime,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[400]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              isDate ? Icons.calendar_today : Icons.access_time,
              color: Color(0xFFE45C58),
            ),
            SizedBox(width: 8),
            Text(
              isDate
                  ? DateFormat('MMM dd, yyyy').format(_selectedDate)
                  : _selectedTime.format(context),
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupplierSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            _buildSupplierSearchField(),
            SizedBox(height: 16),
            _buildTextField(_supplierContactController, 'ຕິດຕໍ່', Icons.phone),
            SizedBox(height: 16),
            _buildTextField(
              _notesController,
              'ໝາຍເຫດ',
              Icons.note,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupplierSearchField() {
    return Column(
      children: [
        TextFormField(
          controller: _supplierSearchController,
          decoration: InputDecoration(
            labelText: 'ຄົ້ນຫາຜູ້ສະໜອງ *',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            prefixIcon: Icon(Icons.search),
            suffixIcon: _supplierNameController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear),
                    onPressed: _clearSupplierSelection,
                  )
                : null,
          ),
          onChanged: _onSupplierSearch,
        ),
        if (_showSupplierSuggestions && _filteredSuppliers.isNotEmpty)
          _buildSuggestionsList(_filteredSuppliers, _selectSupplier),
      ],
    );
  }

  Widget _buildSuggestionsList(
    List<Map<String, dynamic>> suggestions,
    Function(Map<String, dynamic>) onTap, {
    bool isProduct = false,
    int itemIndex = 0,
  }) {
    return Container(
      constraints: BoxConstraints(maxHeight: 200),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          final item = suggestions[index];
          return ListTile(
            dense: true,
            title: Text(
              isProduct
                  ? (item['ProductName'] ?? 'N/A')
                  : (item['SupplierName'] ?? 'N/A'),
            ),
            subtitle: Text(
              isProduct
                  ? 'Stock: ${item['Quantity'] ?? 0}'
                  : (item['Phone'] ?? 'N/A'),
            ),
            onTap: () => onTap(item),
          );
        },
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        prefixIcon: Icon(icon),
      ),
      maxLines: maxLines,
    );
  }

  Widget _buildOrderItemsSection() {
    if (_orderItems.isEmpty) {
      return Container(
        padding: EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'ຍັງບໍ່ມີລາຍການ',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _orderItems
          .asMap()
          .entries
          .map((entry) => _buildOrderItemCard(entry.key))
          .toList(),
    );
  }

  Widget _buildOrderItemCard(int index) {
    final item = _orderItems[index];
    return Card(
      elevation: 2,
      margin: EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Item ${index + 1}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFE45C58),
                  ),
                ),
                IconButton(
                  onPressed: () => _removeOrderItem(index),
                  icon: Icon(Icons.delete, color: Colors.red),
                ),
              ],
            ),
            SizedBox(height: 12),
            _buildProductSearchField(index),
            if (item['ProductID'].toString().isNotEmpty) _buildStockInfo(item),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildQuantityField(index, item)),
                SizedBox(width: 12),
                Expanded(child: _buildPriceField(index, item)),
              ],
            ),
            if (item['TotalCost'] > 0) _buildTotalDisplay(item),
          ],
        ),
      ),
    );
  }

  Widget _buildProductSearchField(int index) {
    return Column(
      children: [
        TextFormField(
          controller: _getProductController(index),
          decoration: InputDecoration(
            labelText: _selectedSupplier != null
                ? 'ຄົ້ນຫາສິນຄ້າ (${_selectedSupplier!['SupplierName']}) *'
                : 'ກະລຸນາເລືອກຜູ້ສະໜອງກ່ອນ *',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            prefixIcon: Icon(Icons.search),
            enabled: _selectedSupplier != null,
          ),
          onChanged: _selectedSupplier != null
              ? (value) => _onProductSearch(index, value)
              : null,
        ),
        if (_selectedSupplier == null)
          Container(
            margin: EdgeInsets.only(top: 8),
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.orange[800], size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'ກະລຸນາເລືອກຜູ້ສະໜອງກ່ອນເພື່ອເບິ່ງສິນຄ້າທີ່ມີຢູ່',
                    style: TextStyle(
                      color: Colors.orange[800],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_showProductSuggestions[index] == true &&
            (_filteredProducts[index]?.isNotEmpty ?? false))
          _buildSuggestionsList(
            _filteredProducts[index]!,
            (product) => _selectProduct(index, product),
            isProduct: true,
            itemIndex: index,
          ),
      ],
    );
  }

  Widget _buildStockInfo(Map<String, dynamic> item) {
    return Container(
      margin: EdgeInsets.only(top: 8),
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Text(
        'Stock: ${item['CurrentStock']}',
        style: TextStyle(color: Colors.blue[800], fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildQuantityField(int index, Map<String, dynamic> item) {
    return TextFormField(
      initialValue: item['OrderQuantity'].toString(),
      decoration: InputDecoration(
        labelText: 'ຈຳນວນ *',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        prefixIcon: Icon(Icons.numbers),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (value) => _updateOrderItem(index, 'OrderQuantity', value),
    );
  }

  Widget _buildPriceField(int index, Map<String, dynamic> item) {
    return TextFormField(
      initialValue: item['ImportPrice'].toString(),
      decoration: InputDecoration(
        labelText: 'ລາຄາ *',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        prefixIcon: Icon(Icons.attach_money),
      ),
      keyboardType: TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      onChanged: (value) => _updateOrderItem(index, 'ImportPrice', value),
    );
  }

  Widget _buildTotalDisplay(Map<String, dynamic> item) {
    return Container(
      margin: EdgeInsets.only(top: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color(0xFFE45C58).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Total: \$${(item['TotalCost'] ?? 0.0).toStringAsFixed(2)}',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFFE45C58),
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildSummarySection() {
    final totalItems = _calculateTotalItems();
    final grandTotal = _calculateGrandTotal();

    return Card(
      elevation: 3,
      color: Color(0xFFE45C58).withOpacity(0.1),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ສະຫຼຸບການສັ່ງຊື້',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFFE45C58),
              ),
            ),
            SizedBox(height: 12),
            _buildSummaryRow('ຈຳນວນທັງໝົດ:', '$totalItems ອັນ'),
            SizedBox(height: 8),
            _buildSummaryRow(
              'ຍອດລວມທັງໝົດ:',
              '${grandTotal.toStringAsFixed(0)} ກີບ',
              isTotal: true,
            ),
            SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitOrder,
                icon: _isSubmitting
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(Icons.save),
                label: Text(
                  _isSubmitting ? 'ກຳລັງສ້າງການສັ່ງຊື້...' : 'ສ້າງການສັ່ງຊື້',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFE45C58),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: FontWeight.bold,
            color: isTotal ? Color(0xFFE45C58) : null,
          ),
        ),
      ],
    );
  }
}
