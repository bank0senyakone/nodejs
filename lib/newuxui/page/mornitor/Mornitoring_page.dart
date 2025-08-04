import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_lect2/newuxui/DBpath.dart';
import 'package:flutter_lect2/newuxui/page/mornitor/activity_log_widget.dart';
import 'package:flutter_lect2/newuxui/widget/app_drawer.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

// --- Data Models ---
class DashboardStats {
  final double sales,
      salesCash,
      salesTransfer,
      inventoryValue,
      averageTransactionValue;
  final int transactions, pendingImports;

  DashboardStats({
    this.sales = 0.0,
    this.salesCash = 0.0,
    this.salesTransfer = 0.0,
    this.inventoryValue = 0.0,
    this.averageTransactionValue = 0.0,
    this.transactions = 0,
    this.pendingImports = 0,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        sales: (json['sales'] ?? 0).toDouble(),
        salesCash: (json['salesCash'] ?? 0).toDouble(),
        salesTransfer: (json['salesTransfer'] ?? 0).toDouble(),
        inventoryValue: (json['inventoryValue'] ?? 0).toDouble(),
        averageTransactionValue:
            (json['averageTransactionValue'] ?? 0).toDouble(),
        transactions: json['transactions'] ?? 0,
        pendingImports: json['pendingImports'] ?? 0,
      );
}

class PurchaseSummary {
  final double totalCost;
  final int orderCount;

  PurchaseSummary({this.totalCost = 0.0, this.orderCount = 0});

  factory PurchaseSummary.fromJson(Map<String, dynamic> json) =>
      PurchaseSummary(
        totalCost: (json['totalPurchaseCost'] ?? 0).toDouble(),
        orderCount: json['purchaseOrderCount'] ?? 0,
      );
}

// [NEW] Profit Insights Model
class ProfitInsights {
  final double grossProfit;
  final double grossProfitMargin;

  ProfitInsights({this.grossProfit = 0.0, this.grossProfitMargin = 0.0});

  factory ProfitInsights.fromJson(Map<String, dynamic> json) => ProfitInsights(
        grossProfit: (json['grossProfit'] ?? 0).toDouble(),
        grossProfitMargin: (json['grossProfitMargin'] ?? 0).toDouble(),
      );
}

// [NEW] Top Profitable Product Model
class TopProfitableProduct {
  final String productName;
  final double totalProfit;

  TopProfitableProduct.fromJson(Map<String, dynamic> json)
      : productName = json['ProductName'] ?? 'Unknown',
        totalProfit = (json['total_profit'] ?? 0).toDouble();
}

class TopProduct {
  final String productName;
  final int totalQuantitySold;

  TopProduct.fromJson(Map<String, dynamic> json)
      : productName = json['ProductName'] ?? 'Unknown',
        totalQuantitySold = json['total_quantity_sold'] ?? 0;
}

class LowStockProduct {
  final String productName;
  final int quantity;
  final int level;

  LowStockProduct.fromJson(Map<String, dynamic> json)
      : productName = json['ProductName'] ?? 'Unknown',
        quantity = json['Quantity'] ?? 0,
        level = json['Level'] ?? 0;
}

class DailySale {
  final DateTime date;
  final double total;
  DailySale.fromJson(Map<String, dynamic> json)
      : date = DateTime.tryParse(json['Date'] ?? '') ?? DateTime.now(),
        total = (json['daily_total'] ?? 0).toDouble();
}

class CategorySale {
  final String categoryName;
  final double total;
  CategorySale.fromJson(Map<String, dynamic> json)
      : categoryName = json['CategoryName'] ?? 'Unknown',
        total = (json['category_total'] ?? 0).toDouble();
}

class ShiftSaleSummary {
  final int shiftId;
  final String employeeName;
  final String? shiftName;
  final int? templateId;
  final DateTime startTime, endTime;
  final double totalSales, cashDifference;

  ShiftSaleSummary.fromJson(Map<String, dynamic> json)
      : shiftId = json['ShiftID'] ?? 0,
        employeeName = json['EmployeeName'] ?? 'N/A',
        shiftName = json['ShiftName'],
        templateId = json['TemplateID'],
        startTime =
            DateTime.tryParse(json['ShiftStartTime'] ?? '') ?? DateTime.now(),
        endTime =
            DateTime.tryParse(json['ShiftEndTime'] ?? '') ?? DateTime.now(),
        totalSales = (json['TotalSales'] ?? 0).toDouble(),
        cashDifference = (json['CashDifference'] ?? 0).toDouble();
}

class EmployeeSaleSummary {
  final String employeeName;
  final double totalSales;
  final int transactionCount;

  EmployeeSaleSummary.fromJson(Map<String, dynamic> json)
      : employeeName = json['EmployeeName'] ?? 'N/A',
        totalSales = (json['total_sales'] ?? 0).toDouble(),
        transactionCount = json['transaction_count'] ?? 0;
}

class DashboardAndLogPage extends StatefulWidget {
  const DashboardAndLogPage({Key? key}) : super(key: key);

  @override
  State<DashboardAndLogPage> createState() => _DashboardAndLogPageState();
}

class _DashboardAndLogPageState extends State<DashboardAndLogPage> {
  final String baseUrl = basePath().bpath();
  bool isLoading = true;

  DashboardStats stats = DashboardStats();
  ProfitInsights profitInsights = ProfitInsights();
  List<TopProduct> topProducts = [];
  List<TopProfitableProduct> topProfitProducts = [];
  List<LowStockProduct> lowStockProducts = [];
  List<DailySale> dailySales = [];
  List<CategorySale> categorySales = [];
  List<ShiftSaleSummary> shiftSales = [];
  List<EmployeeSaleSummary> employeeSales = [];
  PurchaseSummary purchaseSummary = PurchaseSummary();
  int _currentPage = 0; // ຫນ້າປັດຈຸບັນ
  final int _itemsPerPage = 5; // ຈຳນວນສະແດງຕໍ່ໜ້າ

  List<ShiftSaleSummary> _filteredShiftSales = [];
  String? _selectedShiftName;
  String queryParams = '';

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _filterDisplayTitle = 'ຂໍ້ມູນມື້ນີ້';

  @override
  void initState() {
    super.initState();
    _filteredShiftSales = shiftSales;
    _loadData();
  }

  Future<void> _loadData({bool isRefresh = false}) async {
    if (!isRefresh) setState(() => isLoading = true);

    DateFormat apiDateFormat = DateFormat('yyyy-MM-dd');
    String startDateStr = apiDateFormat.format(_startDate);
    String endDateStr = apiDateFormat.format(_endDate);

    if (startDateStr == endDateStr) {
      _filterDisplayTitle =
          'ຂໍ້ມູນວັນທີ ${DateFormat('dd/MM/yyyy').format(_startDate)}';
    } else {
      _filterDisplayTitle =
          'ຂໍ້ມູນຊ່ວງ ${DateFormat('dd/MM/yy').format(_startDate)} - ${DateFormat('dd/MM/yy').format(_endDate)}';
    }

    final queryParams = '?startDate=$startDateStr&endDate=$endDateStr';

    try {
      await Future.wait([
        _fetchDashboardStats(queryParams),
        _fetchProfitInsights(queryParams),
        _fetchPurchaseSummary(queryParams),
        _fetchTopProducts(queryParams),
        _fetchTopProfitProducts(queryParams),
        _fetchLowStockProducts(),
        _fetchDailySales(queryParams),
        _fetchCategorySales(queryParams),
        _fetchShiftSales(queryParams),
        _fetchEmployeeSales(queryParams),
      ]);
    } catch (e) {
      print('Error loading data: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _fetchProfitInsights(String query) async {
    try {
      final response =
          await http.get(Uri.parse('$baseUrl/main/dashboard/insights$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() => profitInsights =
            ProfitInsights.fromJson(json.decode(response.body)));
      }
    } catch (e) {
      print('Error fetching profit insights: $e');
    }
  }

  Future<void> _fetchTopProfitProducts(String query) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/main/dashboard/top-profit-products$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() => topProfitProducts = (json.decode(response.body) as List)
            .map((item) => TopProfitableProduct.fromJson(item))
            .toList());
      }
    } catch (e) {
      print('Error fetching top profit products: $e');
    }
  }

  Future<void> _fetchShiftSales(String query) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/main/dashboard/sales-by-shift$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() => shiftSales = (json.decode(response.body) as List)
            .map((item) => ShiftSaleSummary.fromJson(item))
            .toList());
        _filterShiftSales();
      }
    } catch (e) {
      print('Error fetching shift sales: $e');
    }
  }

  void _filterShiftSales() {
    setState(() {
      if (_selectedShiftName == null) {
        _filteredShiftSales = shiftSales;
      } else {
        _filteredShiftSales = shiftSales
            .where((shift) => shift.shiftName == _selectedShiftName)
            .toList();
      }
    });
  }

  Future<void> _fetchEmployeeSales(String query) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/main/dashboard/sales-by-employee$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() => employeeSales = (json.decode(response.body) as List)
            .map((item) => EmployeeSaleSummary.fromJson(item))
            .toList());
      }
    } catch (e) {
      print('Error fetching employee sales: $e');
    }
  }

  Future<void> _fetchDailySales(String query) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/main/dashboard/daily-sales$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() => dailySales = (json.decode(response.body) as List)
            .map((item) => DailySale.fromJson(item))
            .toList());
      }
    } catch (e) {
      print('Error fetching daily sales: $e');
    }
  }

  Future<void> _fetchCategorySales(String query) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/main/dashboard/sales-by-category$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() => categorySales = (json.decode(response.body) as List)
            .map((item) => CategorySale.fromJson(item))
            .toList());
      }
    } catch (e) {
      print('Error fetching category sales: $e');
    }
  }

  Future<void> _fetchDashboardStats(String query) async {
    try {
      final response =
          await http.get(Uri.parse('$baseUrl/main/dashboard/stats$query'));
      if (response.statusCode == 200 && mounted) {
        setState(
            () => stats = DashboardStats.fromJson(json.decode(response.body)));
      }
    } catch (e) {
      print('Error fetching stats: $e');
    }
  }

  Future<void> _fetchTopProducts(String query) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/main/dashboard/top-products$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() => topProducts = (json.decode(response.body) as List)
            .map((item) => TopProduct.fromJson(item))
            .toList());
      }
    } catch (e) {
      print('Error fetching top products: $e');
    }
  }

  Future<void> _fetchLowStockProducts() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/main/dashboard/low-stock-products'));
      if (response.statusCode == 200 && mounted) {
        setState(() => lowStockProducts = (json.decode(response.body) as List)
            .map((item) => LowStockProduct.fromJson(item))
            .toList());
      }
    } catch (e) {
      print('Error fetching low stock products: $e');
    }
  }

  Future<void> _fetchPurchaseSummary(String query) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/main/dashboard/purchase-summary$query'));
      if (response.statusCode == 200 && mounted) {
        setState(() => purchaseSummary =
            PurchaseSummary.fromJson(json.decode(response.body)));
      }
    } catch (e) {
      print('Error fetching purchase summary: $e');
    }
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      helpText: 'ເລືອກຊ່ວງວັນທີທີ່ຕ້ອງການ',
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: ColorScheme.light(
              primary: Color(0xFFE45C58),
              onPrimary: Colors.white,
              onSurface: Colors.black),
          dialogBackgroundColor: Colors.white,
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
        _loadData();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFE45C58),
      appBar: AppBar(
        title: Text('Dashboard & Log',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Color(0xFFE45C58),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      drawer: AppDrawer(),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFE45C58)))
          : RefreshIndicator(
              onRefresh: () => _loadData(isRefresh: true),
              color: Color(0xFFE45C58),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader()),
                  SliverToBoxAdapter(child: _buildProfitStatsSection()),
                  SliverToBoxAdapter(child: _buildPurchaseSummarySection()),
                  SliverToBoxAdapter(child: _buildMainStatsSection()),
                  SliverToBoxAdapter(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        bool isWideScreen = constraints.maxWidth > 900;
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: isWideScreen
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        flex: 3,
                                        child: _buildDailySalesChartSection()),
                                    SizedBox(width: 16),
                                    Expanded(
                                        flex: 2,
                                        child: _buildCategoryPieChartSection()),
                                  ],
                                )
                              : Column(
                                  children: [
                                    _buildDailySalesChartSection(),
                                    _buildCategoryPieChartSection(),
                                  ],
                                ),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        bool isWideScreen = constraints.maxWidth > 900;
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: isWideScreen
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        child:
                                            _buildTopProfitProductsSection()), // <-- แสดงยอดขายพนักงาน
                                    SizedBox(width: 16),
                                    Expanded(child: _buildTopProductsSection()),
                                  ],
                                )
                              : Column(
                                  children: [
                                    _buildTopProfitProductsSection(), // <-- แสดงยอดขายพนักงาน
                                    _buildTopProductsSection(),
                                  ],
                                ),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                      child: LayoutBuilder(builder: (context, constraints) {
                    bool isWideScreen = constraints.maxWidth > 900;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: isWideScreen
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                    child:
                                        _buildEmployeeSalesSection()), // <-- แสดงยอดขายพนักงาน
                              ],
                            )
                          : Column(
                              children: [
                                _buildEmployeeSalesSection(), // <-- แสดงยอดขายพนักงาน
                              ],
                            ),
                    );
                  })),
                  SliverToBoxAdapter(child: _buildShiftSalesSection()),
                  SliverToBoxAdapter(child: _buildLowStockSection()),
                  SliverToBoxAdapter(
                    child: ActivityLogWidget(
                      queryParams:
                          '?startDate=${DateFormat('yyyy-MM-dd').format(_startDate)}&endDate=${DateFormat('yyyy-MM-dd').format(_endDate)}',
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_filterDisplayTitle,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          ActionChip(
            onPressed: _selectDateRange,
            avatar:
                Icon(Icons.calendar_today, size: 16, color: Color(0xFFE45C58)),
            label: Text('ປ່ຽນຊ່ວງເວລາ',
                style: TextStyle(fontWeight: FontWeight.w500)),
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey.shade300)),
          )
        ],
      ),
    );
  }

  // [NEW] Profit Stats Widget
  Widget _buildProfitStatsSection() {
    final formatCurrency = NumberFormat("#,##0", "en_US");
    final netProfit = profitInsights.grossProfit - purchaseSummary.totalCost;
    final netProfitColor =
        netProfit >= 0 ? Colors.green[800]! : Colors.red[800]!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 0),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.green[50],
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.trending_up, color: Colors.green[800]),
                  SizedBox(width: 8),
                  Text('ພາບລວມກຳໄລ',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: Colors.green[800])),
                ],
              ),
              Divider(height: 24),
              _buildStatRow(
                  'ກຳໄລຂັ້ນຕົ້ນ:',
                  '${formatCurrency.format(profitInsights.grossProfit)} LAK',
                  Icons.attach_money,
                  Colors.green[700] ?? Colors.green),
              _buildStatRow(
                  'ອັດຕາກຳໄລຂັ້ນຕົ້ນ:',
                  '${profitInsights.grossProfitMargin.toStringAsFixed(2)} %',
                  Icons.pie_chart_outline,
                  Colors.green[700] ?? Colors.green),
              Divider(
                color: Colors.green.shade200,
                indent: 20,
                endIndent: 20,
                height: 20,
              ),
              _buildStatRow(
                  'ກຳໄລສຸດທິ(ໂດຍປະມານ):',
                  '${formatCurrency.format(netProfit)} LAK',
                  Icons.account_balance_wallet_outlined,
                  netProfitColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPurchaseSummarySection() {
    final formatCurrency = NumberFormat("#,##0", "en_US");
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 0),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.red[50],
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.shopping_cart_checkout, color: Colors.red[800]),
                  SizedBox(width: 8),
                  Text('ພາບລວມລາຍຈ່າຍ',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: Colors.red[800])),
                ],
              ),
              Divider(height: 24),
              _buildStatRow(
                  'ຍອດສັ່ງຊື້ທັງໝົດ:',
                  '${formatCurrency.format(purchaseSummary.totalCost)} LAK',
                  Icons.receipt_long,
                  Colors.red[700]!),
              _buildStatRow(
                  'ຈຳນວນໃບສັ່ງຊື້:',
                  '${purchaseSummary.orderCount} ໃບ',
                  Icons.description_outlined,
                  Colors.red[700]!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainStatsSection() {
    final formatCurrency = NumberFormat("#,##0", "en_US");
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 0),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bar_chart_rounded, color: Color(0xFFE45C58)),
                  SizedBox(width: 8),
                  Text('ສະຖິຕິແລະການຂາຍ',
                      style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
              Divider(height: 24),
              _buildStatRow(
                  'ຍອດຂາຍລວມ:',
                  '${formatCurrency.format(stats.sales)} LAK',
                  Icons.monetization_on_outlined,
                  Colors.green),
              _buildStatRow(
                  ' - ເງິນສົດ:',
                  '${formatCurrency.format(stats.salesCash)} LAK',
                  Icons.money_outlined,
                  Colors.black54,
                  isSubItem: true),
              _buildStatRow(
                  ' - ເງິນໂອນ:',
                  '${formatCurrency.format(stats.salesTransfer)} LAK',
                  Icons.qr_code,
                  Colors.black54,
                  isSubItem: true),
              Divider(),
              _buildStatRow(
                  'ຍອດຂາຍສະເລ່ຍຕໍ່ບິນ:',
                  '${formatCurrency.format(stats.averageTransactionValue)} LAK',
                  Icons.receipt_long_outlined,
                  Colors.blue),
              _buildStatRow(
                  'ມູນຄ່າສະຕອກທັງໝົດ:',
                  '${formatCurrency.format(stats.inventoryValue)} LAK',
                  Icons.inventory_2_outlined,
                  Colors.purple),
              Divider(),
              _buildStatRow('ຈຳນວນບິນ:', stats.transactions.toString(),
                  Icons.receipt_long_outlined, Colors.blue),
              _buildStatRow(
                  'ຖ້າຢືນຢັນນຳເຂົ້າ:',
                  stats.pendingImports.toString(),
                  Icons.pending_actions_outlined,
                  Colors.orange),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(String title, String value, IconData icon, Color color,
      {bool isSubItem = false}) {
    return ListTile(
      dense: true,
      contentPadding: isSubItem
          ? EdgeInsets.only(left: 56, right: 16, top: 0, bottom: 0)
          : EdgeInsets.symmetric(vertical: 0, horizontal: 16),
      leading: Icon(icon, color: color),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w500)),
      trailing: Text(value,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  // [NEW] Top Profitable Products Widget
  Widget _buildTopProfitProductsSection() {
    final formatCurrency = NumberFormat("#,##0", "en_US");
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.attach_money, color: Colors.green.shade800),
              SizedBox(width: 8),
              Text('5 ອັນດັບສິນຄ້າທີ່ເຮັດກຳໄລສູງສຸດ',
                  style: Theme.of(context).textTheme.titleLarge),
            ]),
            Divider(height: 24),
            if (topProfitProducts.isEmpty)
              Center(
                  child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text("ບໍ່ມີຂໍ້ມູນ")))
            else
              ...topProfitProducts.asMap().entries.map((entry) {
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                      backgroundColor: Colors.green.shade100,
                      child: Text('${entry.key + 1}',
                          style: TextStyle(color: Colors.green.shade800))),
                  title: Text(entry.value.productName,
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  trailing: Text(
                      '+${formatCurrency.format(entry.value.totalProfit)} LAK',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade800)),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopProductsSection() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.star_border, color: Colors.amber.shade800),
              SizedBox(width: 8),
              Text('5 ອັນດັບສິນຄ້າຂາຍດີ',
                  style: Theme.of(context).textTheme.titleLarge),
            ]),
            Divider(height: 24),
            if (topProducts.isEmpty)
              Center(
                  child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text("ບໍ່ມີຂໍ້ມູນການຂາຍໃນຊ່ວງເວລານີ້")))
            else
              ...topProducts.asMap().entries.map((entry) {
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(child: Text('${entry.key + 1}')),
                  title: Text(entry.value.productName,
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  trailing: Text('${entry.value.totalQuantitySold} ລາຍການ',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800)),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildLowStockSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.warning_amber_rounded,
                    color: Colors.orange.shade800),
                SizedBox(width: 8),
                Text('ສິນຄ້າໃກ້ໝົດ',
                    style: Theme.of(context).textTheme.titleLarge),
              ]),
              Divider(height: 24),
              if (lowStockProducts.isEmpty)
                Center(
                    child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text("ບໍ່ມີສິນຄ້າໃກ້ໝົດ")))
              else
                ...lowStockProducts.asMap().entries.map((entry) {
                  LowStockProduct product = entry.value;
                  return ListTile(
                    dense: true,
                    leading: CircleAvatar(
                        backgroundColor: Colors.orange.shade100,
                        child: Icon(Icons.inventory_2_outlined,
                            color: Colors.orange.shade800, size: 20)),
                    title: Text(product.productName,
                        style: TextStyle(fontWeight: FontWeight.w500)),
                    trailing: Text(
                        'ເຫຼືອ ${product.quantity} (ຂັ້ນຕໍ່າ ${product.level})',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orange.shade900)),
                  );
                }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDailySalesChartSection() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ຍອດຂາຍລາຍວັນ', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),
            dailySales.isEmpty
                ? Center(child: Text("ບໍ່ມີຂໍ້ມູນພຽງພໍທີ່ຈະສ້າງກຣາຟ"))
                : AspectRatio(
                    aspectRatio: 1.7,
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(show: true),
                        titlesData: FlTitlesData(
                          rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() >= dailySales.length)
                                return SizedBox();
                              if (value.toInt() %
                                      ((dailySales.length / 5)
                                          .ceil()
                                          .clamp(1, 100)) !=
                                  0) return SizedBox();
                              return SideTitleWidget(
                                axisSide: meta.axisSide,
                                child: Text(
                                    DateFormat('d/M')
                                        .format(dailySales[value.toInt()].date),
                                    style: TextStyle(fontSize: 10)),
                              );
                            },
                          )),
                        ),
                        borderData: FlBorderData(
                            show: true,
                            border: Border.all(color: Colors.grey.shade300)),
                        lineBarsData: [
                          LineChartBarData(
                            spots: dailySales
                                .asMap()
                                .entries
                                .map((e) =>
                                    FlSpot(e.key.toDouble(), e.value.total))
                                .toList(),
                            isCurved: true,
                            color: Color(0xFFE45C58),
                            barWidth: 4,
                            belowBarData: BarAreaData(
                                show: true,
                                color: Color(0xFFE45C58).withOpacity(0.2)),
                          ),
                        ],
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryPieChartSection() {
    final List<Color> chartColors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ສັດສ່ວນຍອດຂາຍຕາມໝວດໝູ່',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),
            categorySales.isEmpty
                ? Center(child: Text("ບໍ່ມີຂໍ້ມູນ"))
                : IntrinsicHeight(
                    child: Row(
                      children: [
                        SizedBox(
                          height: 150,
                          width: 150,
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 40,
                              sections:
                                  categorySales.asMap().entries.map((entry) {
                                final int i = entry.key;
                                final CategorySale sale = entry.value;
                                return PieChartSectionData(
                                  color: chartColors[i % chartColors.length],
                                  value: sale.total,
                                  radius: 50,
                                  title: '',
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children:
                                categorySales.asMap().entries.map((entry) {
                              final int i = entry.key;
                              final CategorySale sale = entry.value;
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4.0),
                                child: Row(
                                  children: [
                                    Container(
                                        width: 16,
                                        height: 16,
                                        color: chartColors[
                                            i % chartColors.length]),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(sale.categoryName)),
                                    const SizedBox(width: 8),
                                    // ส่วนที่ย้ายตัวเลขมา
                                    Text(
                                        NumberFormat.compact()
                                            .format(sale.total),
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmployeeSalesSection() {
    final formatCurrency = NumberFormat("#,##0", "en_US");
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.people_alt_outlined, color: Colors.deepPurple),
              SizedBox(width: 8),
              Text('ຍອດຂາຍຕາມພະນັກງານ',
                  style: Theme.of(context).textTheme.titleLarge),
            ]),
            Divider(height: 24),
            if (employeeSales.isEmpty)
              Center(
                  child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text("ບໍ່ມີຂໍ້ມູນການຂາຍ")))
            else
              ...employeeSales.asMap().entries.map((entry) {
                final summary = entry.value;
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepPurple.shade100,
                    child: Text('${entry.key + 1}',
                        style: TextStyle(
                            color: Colors.deepPurple,
                            fontWeight: FontWeight.bold)),
                  ),
                  title: Text(summary.employeeName,
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text('${summary.transactionCount} transactions'),
                  trailing: Text(
                      '${formatCurrency.format(summary.totalSales)} ກີບ',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple,
                          fontSize: 15)),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftSalesSection() {
    final formatCurrency = NumberFormat("#,##0", "en_US");

    final uniqueShiftNames = shiftSales
        .map((s) => s.shiftName)
        .where((name) => name != null)
        .toSet()
        .toList();

    double totalSelectedShiftSales =
        _filteredShiftSales.fold(0.0, (sum, shift) => sum + shift.totalSales);

    // --- Pagination Logic ---
    final int totalItems = _filteredShiftSales.length;
    final int totalPages = (totalItems / _itemsPerPage).ceil();
    final int startIndex = _currentPage * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > totalItems)
        ? totalItems
        : startIndex + _itemsPerPage;
    final List<ShiftSaleSummary> pagedShifts = (totalItems > 0)
        ? _filteredShiftSales.sublist(startIndex, endIndex)
        : [];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.access_time_filled, color: Colors.cyan.shade700),
                SizedBox(width: 8),
                Text('ສະລຸບຍອດຂາຍຕາມກະເຮັດວຽກ',
                    style: Theme.of(context).textTheme.titleLarge),
              ]),
              Divider(height: 24),

              // Filter Buttons
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ActionChip(
                      label: Text('ALL'),
                      backgroundColor: _selectedShiftName == null
                          ? Colors.cyan.shade100
                          : Colors.grey.shade200,
                      onPressed: () {
                        setState(() {
                          _selectedShiftName = null;
                          _currentPage = 0;
                          _filterShiftSales();
                        });
                      },
                    ),
                    ...uniqueShiftNames.map((shiftName) {
                      if (shiftName == null) return SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(left: 8.0),
                        child: ActionChip(
                          label: Text(shiftName),
                          backgroundColor: _selectedShiftName == shiftName
                              ? Colors.cyan.shade100
                              : Colors.grey.shade200,
                          onPressed: () {
                            setState(() {
                              _selectedShiftName = shiftName;
                              _currentPage = 0;
                              _filterShiftSales();
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),

              // Summary Card for selected shift
              if (_selectedShiftName != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Card(
                    color: Colors.cyan.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('ຍອດຂາຍລວມ "$_selectedShiftName":',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                              '${formatCurrency.format(totalSelectedShiftSales)} ກີບ',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.cyan.shade900)),
                        ],
                      ),
                    ),
                  ),
                ),

              SizedBox(height: 16),
              if (pagedShifts.isEmpty)
                Center(
                    child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text("ບໍ່ມີຂໍ້ມູນຂອງກະທີ່ປິດແລ້ວ")))
              else
                ...pagedShifts.map((shift) {
                  Color diffColor = shift.cashDifference == 0
                      ? Colors.grey
                      : (shift.cashDifference > 0 ? Colors.green : Colors.red);
                  IconData diffIcon = shift.cashDifference == 0
                      ? Icons.check_circle_outline
                      : (shift.cashDifference > 0
                          ? Icons.arrow_upward
                          : Icons.arrow_downward);
                  return ExpansionTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.0)),
                    collapsedShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.0)),
                    title: Text('${shift.shiftName ?? 'ກະ'} #${shift.shiftId}',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('ຂາຍໂດຍ: ${shift.employeeName}'),
                    trailing: Text(
                        '${formatCurrency.format(shift.totalSales)} ກີບ',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.cyan.shade800)),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                        child: Column(
                          children: [
                            _buildDetailRow(
                                'ເວລາເປີດ',
                                DateFormat('HH:mm, dd/MM/yy')
                                    .format(shift.startTime)),
                            _buildDetailRow(
                                'ເວລາປິດ',
                                DateFormat('HH:mm, dd/MM/yy')
                                    .format(shift.endTime)),
                            Divider(height: 15),
                            _buildDetailRow(
                                'ເງິນເກີນ/ຂາດ',
                                '${formatCurrency.format(shift.cashDifference)} ກີບ',
                                diffColor,
                                diffIcon),
                          ],
                        ),
                      )
                    ],
                  );
                }).toList(),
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
      ),
    );
  }

  // Helper widget for detail rows in ExpansionTile
  Widget _buildDetailRow(String label, String value,
      [Color? valueColor, IconData? valueIcon]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (valueIcon != null)
                Icon(valueIcon, color: valueColor, size: 18),
              if (valueIcon != null) SizedBox(width: 4),
              Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.w500, color: valueColor)),
            ],
          )
        ],
      ),
    );
  }
}
