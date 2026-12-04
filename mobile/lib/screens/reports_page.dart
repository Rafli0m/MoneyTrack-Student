import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../services/api_service.dart';
import '../services/app_data_bus.dart';
import '../widgets/retro_widgets.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final ApiService _apiService = ApiService();
  final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  bool _isLoading = true;
  List<dynamic> _transactions = [];
  List<dynamic> _categories = [];
  Map<String, dynamic>? _userData;
  
  // Filters
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedType = ''; // '', 'income', 'expense'
  int? _selectedCategoryId;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  bool _showFilters = true;

  // Report computation variables
  double _totalIncome = 0;
  double _totalExpense = 0;
  double _monthlyBudget = 0;
  double _remainingBudget = 0;
  List<Map<String, dynamic>> _topCategories = [];
  String _periodText = '';

  @override
  void initState() {
    super.initState();
    AppDataBus().transactionsVersion.addListener(_onExternalChange);
    AppDataBus().categoriesVersion.addListener(_onExternalChange);
    AppDataBus().profileVersion.addListener(_onExternalChange);
    _loadInitialData();
  }

  @override
  void dispose() {
    AppDataBus().transactionsVersion.removeListener(_onExternalChange);
    AppDataBus().categoriesVersion.removeListener(_onExternalChange);
    AppDataBus().profileVersion.removeListener(_onExternalChange);
    _searchController.dispose();
    super.dispose();
  }

  void _onExternalChange() {
    if (mounted) _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final user = await _apiService.getUser();
      final cats = await _apiService.getCategories();
      setState(() {
        _userData = user;
        _categories = cats;
      });
      await _fetchTransactions();
    } catch (e) {
      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchTransactions() async {
    setState(() {
      _isLoading = true;
    });

    final dateFromStr = _dateFrom != null ? DateFormat('yyyy-MM-dd').format(_dateFrom!) : null;
    final dateToStr = _dateTo != null ? DateFormat('yyyy-MM-dd').format(_dateTo!) : null;

    try {
      // Fetch transactions with a page size of 200 for reports page
      final data = await _apiService.getTransactions(
        dateFrom: dateFromStr,
        dateTo: dateToStr,
        categoryId: _selectedCategoryId,
        tipe: _selectedType,
        search: _searchQuery,
        page: 1,
        perPage: 200,
      );

      setState(() {
        _transactions = data['data'] as List<dynamic>;
        _isLoading = false;
      });
    } catch (e) {
      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSnackbar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: RetroTextStyles.mono(color: RetroColors.white)),
        backgroundColor: isError ? RetroColors.red : RetroColors.green,
      ),
    );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedType = '';
      _selectedCategoryId = null;
      _dateFrom = null;
      _dateTo = null;
    });
    _fetchTransactions();
  }

  Future<void> _compileReportData() async {
    // Show visual loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: RetroColors.black),
      ),
    );

    try {
      final settings = await _apiService.getSettings();
      final now = DateTime.now();
      final effectiveFrom = _dateFrom ?? DateTime(now.year, now.month, 1);
      final effectiveTo = _dateTo ?? DateTime(now.year, now.month + 1, 0);
      final dateFromStr = DateFormat('yyyy-MM-dd').format(effectiveFrom);
      final dateToStr = DateFormat('yyyy-MM-dd').format(effectiveTo);

      // Fetch transactions scoped to selected/current month so expenses align with monthly_budget
      final data = await _apiService.getTransactions(
        dateFrom: dateFromStr,
        dateTo: dateToStr,
        categoryId: _selectedCategoryId,
        tipe: '',
        search: _searchQuery,
        page: 1,
        perPage: 1000,
      );

      final list = data['data'] as List<dynamic>;
      
      double income = 0;
      double expense = 0;
      final Map<String, double> catTotals = {};

      for (var t in list) {
        final double nominal = parseDouble(t['nominal']);
        final String type = t['tipe'] ?? 'expense';
        if (type == 'income') {
          income += nominal;
        } else {
          expense += nominal;
          final category = t['category'];
          final String catName = (category is Map && category['nama_kategori'] != null)
              ? category['nama_kategori'].toString()
              : 'Lainnya';
          catTotals[catName] = (catTotals[catName] ?? 0.0) + nominal;
        }
      }

      final budget = parseDouble(settings['monthly_budget']);
      final remaining = budget - expense;

      final sortedCats = catTotals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final topCats = sortedCats.take(3).map((e) => {
        'category': e.key,
        'total': e.value,
      }).toList();

      String period = '';
      if (_dateFrom != null && _dateTo != null) {
        period = '${DateFormat('dd MMM yyyy').format(_dateFrom!)} - ${DateFormat('dd MMM yyyy').format(_dateTo!)}';
      } else {
        period = DateFormat('MMMM yyyy').format(now);
      }

      // Pop the loading spinner
      if (!mounted) return;
      Navigator.of(context).pop();

      setState(() {
        _totalIncome = income;
        _totalExpense = expense;
        _monthlyBudget = budget;
        _remainingBudget = remaining;
        _topCategories = topCats;
        _periodText = period;
      });
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        _showSnackbar('Gagal menyusun laporan keuangan.', isError: true);
      }
      rethrow;
    }
  }

  void _openParentReportModal() async {
    try {
      await _compileReportData();
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) {
          final isSurplus = _remainingBudget >= 0;
          return RetroDialog(
            title: 'LAPORAN KEUANGAN',
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'LAPORAN ${_userData?['name']?.toUpperCase() ?? 'PENGGUNA'}',
                          textAlign: TextAlign.center,
                          style: RetroTextStyles.pixel(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'MoneyTrack',
                          style: RetroTextStyles.body(fontSize: 11, color: RetroColors.grayDark),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: RetroColors.grayLight,
                            border: Border.all(color: RetroColors.black, width: 2),
                          ),
                          child: Text(
                            'PERIODE: $_periodText',
                            style: RetroTextStyles.mono(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const DashedDivider(color: RetroColors.black),
                  const SizedBox(height: 12),
                  
                  // Stats blocks
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xffE3F2FD),
                            border: Border.all(color: RetroColors.black, width: 2),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ANGGARAN',
                                style: RetroTextStyles.body(fontSize: 9, color: RetroColors.grayDark),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  currencyFormatter.format(_monthlyBudget),
                                  style: RetroTextStyles.pixel(fontSize: 16, color: RetroColors.blueDark, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xffFFF3E0),
                            border: Border.all(color: RetroColors.black, width: 2),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PENGELUARAN',
                                style: RetroTextStyles.body(fontSize: 9, color: RetroColors.grayDark),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  currencyFormatter.format(_totalExpense),
                                  style: RetroTextStyles.pixel(fontSize: 16, color: RetroColors.red, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xffE8F5E9),
                      border: Border.all(color: RetroColors.black, width: 2),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSurplus ? Icons.favorite : Icons.heart_broken_outlined,
                          color: isSurplus ? RetroColors.green : RetroColors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SISA ANGGARAN',
                                style: RetroTextStyles.body(fontSize: 9, color: RetroColors.grayDark),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  currencyFormatter.format(_remainingBudget),
                                  style: RetroTextStyles.pixel(
                                    fontSize: 20, 
                                    color: isSurplus ? RetroColors.green : RetroColors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const DashedDivider(color: RetroColors.black),
                  const SizedBox(height: 12),

                  // AI Note Box
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: RetroColors.grayLight,
                      border: Border.all(color: RetroColors.black, width: 2),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         const Icon(Icons.assignment_outlined, color: RetroColors.blueDark, size: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CATATAN MANDIRI:',
                                style: RetroTextStyles.pixel(
                                  fontSize: 12,
                                  color: RetroColors.blueDark,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isSurplus
                                    ? '${_userData?['name'] ?? 'Pengguna'} berhasil menghemat anggaran sebesar ${currencyFormatter.format(_remainingBudget)} untuk ditabung.'
                                    : '${_userData?['name'] ?? 'Pengguna'} melebihi anggaran sebesar ${currencyFormatter.format(_remainingBudget.abs())}. Perlu lebih berhemat lagi!',
                                style: RetroTextStyles.body(fontSize: 11),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    'Nilai Kemandirian: ',
                                    style: RetroTextStyles.body(fontSize: 10, color: RetroColors.grayDark),
                                  ),
                                  Text(
                                    isSurplus ? '★★★★★' : '★★★☆☆',
                                    style: RetroTextStyles.body(fontSize: 11, color: RetroColors.orange, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Top Categories Section
                  if (_topCategories.isNotEmpty) ...[
                    Text(
                      'TOP 3 BELANJA:',
                      style: RetroTextStyles.pixel(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...List.generate(_topCategories.length, (idx) {
                      final item = _topCategories[idx];
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: RetroColors.white,
                          border: Border.all(color: RetroColors.black, width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 18,
                                  height: 18,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: RetroColors.yellow,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${idx + 1}',
                                    style: RetroTextStyles.mono(fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item['category'],
                                  style: RetroTextStyles.body(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Text(
                              currencyFormatter.format(item['total']),
                              style: RetroTextStyles.body(fontSize: 12, color: RetroColors.red, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
            actions: [
              RetroButton(
                width: 90,
                backgroundColor: RetroColors.grayLight,
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'TUTUP',
                  style: RetroTextStyles.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              RetroButton(
                width: 150,
                backgroundColor: RetroColors.green,
                onPressed: () {
                  Navigator.of(context).pop();
                  _sharePDFReport();
                },
                child: Text(
                  'BAGIKAN PDF',
                  style: RetroTextStyles.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      );
    } catch (_) {}
  }

  String _sanitizeForPdf(String text) {
    return text.replaceAll('\u00A0', ' ').replaceAll(RegExp(r'[^\x00-\x7F]'), '');
  }

  Future<void> _sharePDFReport() async {
    final pdf = pw.Document();

    final isSurplus = _remainingBudget >= 0;
    final stars = isSurplus ? '[ * * * * * ]' : '[ * * * . . ]';
    final ratingLabel = isSurplus ? 'SANGAT BAIK' : 'PERLU PENINGKATAN';
    final userName = _sanitizeForPdf('${_userData?['name'] ?? 'Pengguna'}').toUpperCase();
    final note = isSurplus
        ? '$userName berhasil menghemat anggaran sebesar ${currencyFormatter.format(_remainingBudget)} untuk ditabung.'
        : '$userName melebihi anggaran sebesar ${currencyFormatter.format(_remainingBudget.abs())}. Perlu lebih berhemat lagi!';

    final pdfTheme = pw.ThemeData.withFont(
      base: pw.Font.courier(),
      bold: pw.Font.courierBold(),
      italic: pw.Font.courierOblique(),
    );

    final creamColor = PdfColor.fromHex('#FFF8E7');
    final blackColor = PdfColor.fromHex('#1A1A2E');
    final yellowColor = PdfColor.fromHex('#FFD93D');
    final greenColor = PdfColor.fromHex('#27AE60');
    final redColor = PdfColor.fromHex('#E74C3C');
    final tealColor = PdfColor.fromHex('#2DD4BF');

    pdf.addPage(
      pw.Page(
        theme: pdfTheme,
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(24),
            decoration: pw.BoxDecoration(
              color: creamColor,
              border: pw.Border.all(color: blackColor, width: 3),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: pw.BoxDecoration(
                    color: yellowColor,
                    border: pw.Border.all(color: blackColor, width: 2),
                  ),
                  child: pw.Center(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'MONEYTRACK',
                          style: pw.TextStyle(
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                            color: blackColor,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'LAPORAN KEUANGAN $userName',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: blackColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(height: 20),

                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    border: pw.Border.all(color: blackColor, width: 2),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('NAMA PENGGUNA:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          pw.Text(_sanitizeForPdf('${_userData?['name'] ?? 'Pengguna'}').toUpperCase(), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('PERIODE:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          pw.Text(_sanitizeForPdf(_periodText), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                pw.Text('STATUS KEUANGAN:', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: blackColor)),
                pw.SizedBox(height: 6),
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    border: pw.Border.all(color: blackColor, width: 2),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Anggaran Bulanan', style: const pw.TextStyle(fontSize: 11)),
                          pw.Text(_sanitizeForPdf(currencyFormatter.format(_monthlyBudget)), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: blackColor)),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Total Pemasukan', style: const pw.TextStyle(fontSize: 11)),
                          pw.Text(_sanitizeForPdf(currencyFormatter.format(_totalIncome)), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: greenColor)),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Total Pengeluaran', style: const pw.TextStyle(fontSize: 11)),
                          pw.Text(_sanitizeForPdf(currencyFormatter.format(_totalExpense)), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: redColor)),
                        ],
                      ),
                      pw.SizedBox(height: 8),
                      pw.Divider(thickness: 1, color: blackColor),
                      pw.SizedBox(height: 8),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('SISA ANGGARAN:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: pw.BoxDecoration(
                              color: isSurplus ? greenColor : redColor,
                              border: pw.Border.all(color: blackColor, width: 1.5),
                            ),
                            child: pw.Text(
                              '${_sanitizeForPdf(currencyFormatter.format(_remainingBudget))} (${isSurplus ? 'SURPLUS' : 'DEFISIT'})',
                              style: pw.TextStyle(
                                color: PdfColors.white,
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                pw.Text('EVALUASI KEMANDIRIAN:', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: blackColor)),
                pw.SizedBox(height: 6),
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: tealColor,
                    border: pw.Border.all(color: blackColor, width: 2),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        _sanitizeForPdf('"$note"'),
                        style: pw.TextStyle(
                          fontStyle: pw.FontStyle.italic,
                          fontSize: 11,
                          color: blackColor,
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Divider(thickness: 1, color: blackColor),
                      pw.SizedBox(height: 6),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('NILAI KEMANDIRIAN:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                          pw.Text('$stars ($ratingLabel)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                if (_topCategories.isNotEmpty) ...[
                  pw.Text('TOP 3 BELANJA:', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: blackColor)),
                  pw.SizedBox(height: 6),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      border: pw.Border.all(color: blackColor, width: 2),
                    ),
                    child: pw.Column(
                      children: List.generate(_topCategories.length, (idx) {
                        final item = _topCategories[idx];
                        return pw.Padding(
                          padding: pw.EdgeInsets.only(bottom: idx == _topCategories.length - 1 ? 0 : 6),
                          child: pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('${idx + 1}. ${_sanitizeForPdf(item['category'])}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                              pw.Text(_sanitizeForPdf(currencyFormatter.format(item['total'])), style: pw.TextStyle(color: redColor, fontWeight: pw.FontWeight.bold)),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],

                pw.Spacer(),
                pw.Align(
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    'Laporan ini digenerate secara otomatis oleh Aplikasi MoneyTrack.',
                    style: pw.TextStyle(fontSize: 9, color: PdfColor.fromHex('#808080')),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    try {
      await Printing.sharePdf(bytes: await pdf.save(), filename: 'Laporan_Keuangan_MoneyTrack.pdf');
    } catch (e) {
      _showSnackbar('Gagal membagikan PDF: $e', isError: true);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      appBar: const RetroAppBar(title: 'Laporan Keuangan'),
      body: RetroBackground(
        child: Column(
          children: [
            // Top buttons Row (PARENT REPORT & EXPORT CSV)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: RetroButton(
                backgroundColor: RetroColors.grayLight,
                onPressed: _openParentReportModal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.visibility_outlined, size: 14, color: RetroColors.black),
                    const SizedBox(width: 4),
                    Text(
                      'LIHAT LAPORAN ORANG TUA',
                      style: RetroTextStyles.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Filter Toggle Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.filter_list, size: 16, color: RetroColors.grayDark),
                      const SizedBox(width: 6),
                      Text(
                        'FILTER PENCARIAN',
                        style: RetroTextStyles.pixel(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _showFilters = !_showFilters;
                      });
                    },
                    child: Text(
                      _showFilters ? 'SEMBUNYIKAN' : 'TAMPILKAN',
                      style: RetroTextStyles.mono(fontSize: 11, color: RetroColors.blueDark, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),

            // Filters Card
            if (_showFilters)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: RetroCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Search field
                      TextField(
                        onChanged: (val) {
                          _searchQuery = val.trim();
                        },
                        controller: _searchController,
                        style: RetroTextStyles.body(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Cari keterangan...',
                          hintStyle: RetroTextStyles.body(fontSize: 13, color: RetroColors.gray),
                          prefixIcon: const Icon(Icons.search, size: 18, color: RetroColors.black),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8),
                          border: InputBorder.none,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const DashedDivider(color: RetroColors.grayLight),
                      const SizedBox(height: 6),

                      // Date range picker
                      GestureDetector(
                        onTap: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: RetroColors.black,
                                    onPrimary: RetroColors.white,
                                    surface: RetroColors.cream,
                                    onSurface: RetroColors.black,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null) {
                            setState(() {
                              _dateFrom = picked.start;
                              _dateTo = picked.end;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          decoration: BoxDecoration(
                            color: RetroColors.white,
                            border: Border.all(color: RetroColors.black, width: 1.5),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _dateFrom != null && _dateTo != null
                                    ? '${DateFormat('dd/MM/yy').format(_dateFrom!)} - ${DateFormat('dd/MM/yy').format(_dateTo!)}'
                                    : 'PILIH RENTANG TANGGAL',
                                style: RetroTextStyles.body(fontSize: 12),
                              ),
                              const Icon(Icons.calendar_today, size: 14, color: RetroColors.black),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      Row(
                        children: [
                          // Category selector
                          Expanded(
                            child: Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: RetroColors.white,
                                border: Border.all(color: RetroColors.black, width: 1.5),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int?>(
                                  value: _selectedCategoryId,
                                  hint: Text('KATEGORI', style: RetroTextStyles.body(fontSize: 11)),
                                  isExpanded: true,
                                  icon: const Icon(Icons.arrow_drop_down, color: RetroColors.black),
                                  style: RetroTextStyles.body(fontSize: 12),
                                  items: [
                                    DropdownMenuItem<int?>(
                                      value: null,
                                      child: Text('SEMUA KATEGORI', style: RetroTextStyles.body(fontSize: 11)),
                                    ),
                                    ..._categories.map((c) => DropdownMenuItem<int?>(
                                          value: c['id'],
                                          child: Text(
                                            (c['nama_kategori'] as String).toUpperCase(),
                                            style: RetroTextStyles.body(fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        )),
                                  ],
                                  onChanged: (val) {
                                    setState(() {
                                      _selectedCategoryId = val;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          
                          // Type selector
                          Expanded(
                            child: Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: RetroColors.white,
                                border: Border.all(color: RetroColors.black, width: 1.5),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedType,
                                  isExpanded: true,
                                  icon: const Icon(Icons.arrow_drop_down, color: RetroColors.black),
                                  style: RetroTextStyles.body(fontSize: 12),
                                  items: [
                                    DropdownMenuItem<String>(
                                      value: '',
                                      child: Text('SEMUA TIPE', style: RetroTextStyles.body(fontSize: 11)),
                                    ),
                                    DropdownMenuItem<String>(
                                      value: 'income',
                                      child: Text('↑ PEMASUKAN', style: RetroTextStyles.body(fontSize: 11, color: RetroColors.green, fontWeight: FontWeight.bold)),
                                    ),
                                    DropdownMenuItem<String>(
                                      value: 'expense',
                                      child: Text('↓ PENGELUARAN', style: RetroTextStyles.body(fontSize: 11, color: RetroColors.red, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    setState(() {
                                      _selectedType = val ?? '';
                                    });
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Filter buttons
                      Row(
                        children: [
                          Expanded(
                            child: RetroButton(
                              height: 38,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              backgroundColor: RetroColors.grayLight,
                              onPressed: _resetFilters,
                              child: Text(
                                'RESET',
                                style: RetroTextStyles.mono(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RetroButton(
                              height: 38,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              backgroundColor: RetroColors.yellow,
                              onPressed: _fetchTransactions,
                              child: Text(
                                'GO',
                                style: RetroTextStyles.mono(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 10),

            // Transactions list
            Expanded(
              child: _isLoading && _transactions.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: RetroColors.black),
                    )
                  : _transactions.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 40),
                            Center(
                              child: SizedBox(
                                width: 280,
                                child: RetroCard(
                                  backgroundColor: RetroColors.cream,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.search_off, size: 48, color: RetroColors.grayDark),
                                      const SizedBox(height: 12),
                                      Text(
                                        'TRANSAKSI KOSONG',
                                        style: RetroTextStyles.pixel(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Tidak ada data transaksi yang sesuai.',
                                        style: RetroTextStyles.body(fontSize: 12),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : RefreshIndicator(
                          onRefresh: _fetchTransactions,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            itemCount: _transactions.length,
                            itemBuilder: (context, index) {
                              final tx = _transactions[index];
                              final double nominal = parseDouble(tx['nominal']);
                              final String type = tx['tipe'] ?? 'expense';
                              final isIncome = type == 'income';
                              final String dateStr = tx['tanggal'] ?? '';
                              final String ket = tx['keterangan'] ?? '';
                              
                              final category = tx['category'];
                              final String catName = category != null ? category['nama_kategori'] : 'Lainnya';
                              final String hexColor = category != null ? category['color'] : '#C0C0C0';
                              Color catColor = RetroColors.gray;
                              try {
                                catColor = Color(int.parse(hexColor.replaceFirst('#', '0xff')));
                              } catch (_) {}

                              String dateText = dateStr;
                              try {
                                final parsed = DateTime.parse(dateStr);
                                dateText = DateFormat('dd MMM yyyy').format(parsed);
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
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                    leading: Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: catColor,
                                        border: Border.all(color: RetroColors.black, width: 2),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        catName.isNotEmpty ? catName.substring(0, 1).toUpperCase() : 'L',
                                        style: RetroTextStyles.mono(fontSize: 16, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    title: Text(
                                      ket.isEmpty ? catName.toUpperCase() : ket,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: RetroTextStyles.mono(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                    subtitle: Text(
                                      '$dateText | $catName',
                                      style: RetroTextStyles.body(fontSize: 11, color: RetroColors.grayDark),
                                    ),
                                    trailing: Text(
                                      '${isIncome ? '+' : '-'}${currencyFormatter.format(nominal)}',
                                      style: RetroTextStyles.pixel(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isIncome ? RetroColors.green : RetroColors.red,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}


