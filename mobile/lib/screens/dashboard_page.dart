import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/app_data_bus.dart';
import '../widgets/retro_widgets.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final ApiService _apiService = ApiService();
  final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  bool _isLoading = true;
  String _trendFilter = 'daily'; // 'daily', 'weekly', 'monthly'
  Map<String, dynamic>? _dashboardData;
  Map<String, dynamic>? _userData;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    AppDataBus().transactionsVersion.addListener(_onExternalChange);
    AppDataBus().profileVersion.addListener(_onExternalChange);
    _fetchData();
  }

  @override
  void dispose() {
    AppDataBus().transactionsVersion.removeListener(_onExternalChange);
    AppDataBus().profileVersion.removeListener(_onExternalChange);
    super.dispose();
  }

  void _onExternalChange() {
    if (mounted) _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _apiService.getUser();
      final data = await _apiService.getDashboard(_trendFilter);
      if (!mounted) return;
      setState(() {
        _userData = user;
        _dashboardData = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _changeTrendFilter(String filter) {
    if (_trendFilter == filter) return;
    setState(() {
      _trendFilter = filter;
    });
    _fetchData();
  }

  Widget _buildTrendChart(List<dynamic> trend) {
    if (trend.isEmpty) {
      return SizedBox(
        height: 150,
        child: Center(
          child: Text(
            'TIDAK ADA DATA TREN',
            style: RetroTextStyles.pixel(fontSize: 18, color: RetroColors.grayDark),
          ),
        ),
      );
    }

    // Find max value to scale heights
    double maxVal = 1.0;
    for (var item in trend) {
      final double exp = parseDouble(item['expense']);
      final double inc = parseDouble(item['income']);
      if (exp > maxVal) maxVal = exp;
      if (inc > maxVal) maxVal = inc;
    }

    return Container(
      height: 180,
      padding: const EdgeInsets.only(top: 16, bottom: 8, left: 8, right: 8),
      decoration: BoxDecoration(
        color: RetroColors.black,
        border: Border.all(color: RetroColors.black, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: trend.map<Widget>((item) {
          final double exp = parseDouble(item['expense']);
          final double inc = parseDouble(item['income']);
          final String date = item['date'] ?? '';

          // Scale heights (max height = 110)
          final double expHeight = maxVal > 0 ? (exp / maxVal) * 110 : 0;
          final double incHeight = maxVal > 0 ? (inc / maxVal) * 110 : 0;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Income bar (Green)
                      if (inc > 0)
                        Container(
                          width: 10,
                          height: incHeight.clamp(2.0, 110.0),
                          decoration: BoxDecoration(
                            color: RetroColors.greenLight,
                            border: Border.all(color: RetroColors.black, width: 1),
                          ),
                        )
                      else
                        const SizedBox(width: 10),
                      const SizedBox(width: 2),
                      // Expense bar (Red)
                      if (exp > 0)
                        Container(
                          width: 10,
                          height: expHeight.clamp(2.0, 110.0),
                          decoration: BoxDecoration(
                            color: RetroColors.redLight,
                            border: Border.all(color: RetroColors.black, width: 1),
                          ),
                        )
                      else
                        const SizedBox(width: 10),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      date.length > 6 ? date.substring(0, 3) : date,
                      maxLines: 1,
                      style: RetroTextStyles.pixel(
                        fontSize: 12,
                        color: RetroColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      appBar: const RetroAppBar(title: 'Dashboard'),
      body: RetroBackground(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          child: _isLoading && _dashboardData == null
              ? const Center(
                  child: CircularProgressIndicator(color: RetroColors.black),
                )
              : _errorMessage != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: RetroCard(
                          backgroundColor: RetroColors.redLight,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'ERROR MEMUAT DATA',
                                style: RetroTextStyles.pixel(fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Text(_errorMessage!, style: RetroTextStyles.body()),
                              const SizedBox(height: 16),
                              RetroButton(
                                width: 120,
                                onPressed: _fetchData,
                                child: Text('COBA LAGI', style: RetroTextStyles.mono()),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Welcome txt banner
                          _buildWelcomeBanner(),
                          const SizedBox(height: 16),

                          // Budget progress banner
                          _buildBudgetBanner(),
                          const SizedBox(height: 16),

                          // Balance Card (Main Panel)
                          Row(
                            children: [
                              Expanded(
                                child: RetroCard(
                                  backgroundColor: RetroColors.blueLight,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Image.asset('assets/images/balance.png', height: 16, width: 16, fit: BoxFit.contain),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                'SALDO UTAMA',
                                                style: RetroTextStyles.mono(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      FittedBox(
                                        child: Text(
                                          currencyFormatter.format(parseDouble(_dashboardData?['all_time_balance'])),
                                          style: RetroTextStyles.pixel(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: RetroCard(
                                  backgroundColor: RetroColors.yellow,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Image.asset('assets/images/tag.png', height: 16, width: 16, fit: BoxFit.contain),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                'SISA ANGGARAN',
                                                style: RetroTextStyles.mono(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      FittedBox(
                                        child: Text(
                                          parseDouble(_dashboardData?['monthly_budget']) > 0
                                              ? currencyFormatter.format(
                                                  parseDouble(_dashboardData?['monthly_budget']) -
                                                      parseDouble(_dashboardData?['current_month_expense']),
                                                )
                                              : 'Belum diatur',
                                          style: RetroTextStyles.pixel(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Income / Expense Row
                          Row(
                            children: [
                              Expanded(
                                child: RetroCard(
                                  backgroundColor: RetroColors.greenLight,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Image.asset('assets/images/income.png', height: 16, width: 16, fit: BoxFit.contain),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                'PEMASUKAN',
                                                style: RetroTextStyles.mono(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                    FittedBox(
                                      child: Text(
                                        currencyFormatter.format(parseDouble(_dashboardData?['total_income'])),
                                        style: RetroTextStyles.pixel(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: RetroCard(
                                backgroundColor: RetroColors.redLight,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Image.asset('assets/images/expense.png', height: 16, width: 16, fit: BoxFit.contain),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              'PENGELUARAN',
                                              style: RetroTextStyles.mono(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    FittedBox(
                                      child: Text(
                                        currencyFormatter.format(parseDouble(_dashboardData?['total_expense'])),
                                        style: RetroTextStyles.pixel(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Trend Filter Buttons
                        Row(
                          children: [
                            Expanded(
                              child: _buildTrendFilterTab('daily', 'Harian'),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildTrendFilterTab('weekly', 'Mingguan'),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildTrendFilterTab('monthly', 'Bulanan'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Trend Chart Card
                        RetroCard(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'GRAFIK ARUS KAS',
                                    style: RetroTextStyles.mono(fontWeight: FontWeight.bold),
                                  ),
                                  Row(
                                    children: [
                                      Container(width: 10, height: 10, color: RetroColors.greenLight),
                                      const SizedBox(width: 4),
                                      Text('MASUK', style: RetroTextStyles.pixel(fontSize: 11)),
                                      const SizedBox(width: 10),
                                      Container(width: 10, height: 10, color: RetroColors.redLight),
                                      const SizedBox(width: 4),
                                      Text('KELUAR', style: RetroTextStyles.pixel(fontSize: 11)),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _buildTrendChart(_dashboardData?['spending_trend'] ?? []),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Recent Transactions Header
                        Text(
                          'TRANSAKSI TERBARU',
                          style: RetroTextStyles.mono(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 8),

                        // Recent Transactions List
                        _buildRecentTransactionsList(),
                      ],
                    ),
                  ),
        ),
      ),
    );
  }

  Widget _buildTrendFilterTab(String val, String label) {
    final bool isSel = _trendFilter == val;
    return GestureDetector(
      onTap: () => _changeTrendFilter(val),
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: isSel ? RetroColors.blue : RetroColors.white,
          border: Border.all(color: RetroColors.black, width: 2),
          boxShadow: isSel
              ? []
              : const [
                  BoxShadow(
                    color: RetroColors.black,
                    offset: Offset(2, 2),
                    blurRadius: 0,
                  ),
                ],
        ),
        transform: isSel ? Matrix4.translationValues(2, 2, 0) : Matrix4.identity(),
        alignment: Alignment.center,
        child: Text(
          label.toUpperCase(),
          style: RetroTextStyles.pixel(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isSel ? RetroColors.white : RetroColors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    final currentMonth = DateFormat('MMMM yyyy').format(DateTime.now());
    final txCount = _dashboardData?['transaction_count'] ?? 0;
    final name = _userData?['name'] ?? 'Pengguna';

    return RetroWindow(
      title: '📁 WELCOME.TXT',
      icon: Image.asset('assets/images/logo.png', height: 16, width: 16, fit: BoxFit.contain),
      child: Container(
        padding: const EdgeInsets.all(14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SELAMAT DATANG, $name!',
                    style: RetroTextStyles.pixel(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: RetroColors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'MoneyTrack siap membantumu mengelola keuangan dengan bijak. Catat pengeluaranmu secara teratur!',
                    style: RetroTextStyles.body(
                      fontSize: 12,
                      color: RetroColors.black,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildWelcomeBadge(Icons.calendar_today, 'BULAN: $currentMonth'),
                      _buildWelcomeBadge(Icons.analytics_outlined, 'TRANSAKSI: ${txCount}X'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Vector drawn mascot robot
            const RetroMascot(width: 76, height: 76),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: RetroColors.yellow,
        border: Border.all(color: RetroColors.black, width: 2),
        boxShadow: const [
          BoxShadow(
            color: RetroColors.black,
            offset: Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: RetroColors.black),
          const SizedBox(width: 4),
          Text(
            label.toUpperCase(),
            style: RetroTextStyles.mono(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: RetroColors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetBanner() {
    final double budget = parseDouble(_dashboardData?['monthly_budget']);
    final double expense = parseDouble(_dashboardData?['current_month_expense']);
    if (budget <= 0) return const SizedBox.shrink();

    final double pct = (expense / budget).clamp(0.0, 1.0);
    final isDanger = pct >= 0.9;
    final isWarning = pct >= 0.7 && pct < 0.9;
    final Color barColor = isDanger
        ? RetroColors.red
        : isWarning
            ? RetroColors.orange
            : RetroColors.green;

    return RetroCard(
      padding: const EdgeInsets.all(12),
      backgroundColor: RetroColors.paper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'BATAS ANGGARAN BULAN INI',
                style: RetroTextStyles.mono(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              Text(
                '${(pct * 100).toStringAsFixed(0)}%',
                style: RetroTextStyles.pixel(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDanger ? RetroColors.red : RetroColors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Retro Progress Bar
          Container(
            height: 18,
            decoration: BoxDecoration(
              color: RetroColors.grayLight,
              border: Border.all(color: RetroColors.black, width: 2.5),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: pct,
              child: Container(
                decoration: BoxDecoration(
                  color: barColor,
                  border: pct > 0
                      ? const Border(
                          right: BorderSide(color: RetroColors.black, width: 2.5),
                        )
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Terpakai ${currencyFormatter.format(expense)} dari ${currencyFormatter.format(budget)}',
            style: RetroTextStyles.body(
              fontSize: 12,
              color: RetroColors.grayDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactionsList() {
    final List<dynamic> txs = _dashboardData?['recent_transactions'] ?? [];

    if (txs.isEmpty) {
      return RetroCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24.0),
          child: Center(
            child: Text(
              'BELUM ADA TRANSAKSI',
              style: RetroTextStyles.mono(
                color: RetroColors.grayDark,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: txs.map<Widget>((tx) {
        final double nominal = parseDouble(tx['nominal']);
        final String type = tx['tipe'] ?? 'expense';
        final isIncome = type == 'income';
        final String ket = tx['keterangan'] ?? '';
        final String date = tx['tanggal'] ?? '';

        // Category info
        final category = tx['category'];
        final String catName = category != null ? category['nama_kategori'] : 'Lainnya';
        final String hexColor = category != null ? category['color'] : '#C0C0C0';
        Color catColor = RetroColors.gray;
        try {
          catColor = Color(int.parse(hexColor.replaceFirst('#', '0xff')));
        } catch (_) {}

        return Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: Container(
            decoration: BoxDecoration(
              color: RetroColors.paper,
              border: Border.all(color: RetroColors.black, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: RetroColors.black,
                  offset: Offset(2, 2),
                  blurRadius: 0,
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: catColor,
                  border: Border.all(color: RetroColors.black, width: 2),
                ),
                child: Center(
                  child: getCategoryIcon(catName, size: 26),
                ),
              ),
              title: Text(
                ket.isEmpty ? catName.toUpperCase() : ket,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RetroTextStyles.mono(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              subtitle: Text(
                '$date | $catName',
                style: RetroTextStyles.body(fontSize: 11, color: RetroColors.grayDark),
              ),
              trailing: Text(
                '${isIncome ? '+' : '-'}${currencyFormatter.format(nominal)}',
                style: RetroTextStyles.pixel(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isIncome ? RetroColors.green : RetroColors.red,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
