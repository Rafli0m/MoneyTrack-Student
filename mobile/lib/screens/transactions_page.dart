import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/app_data_bus.dart';
import '../widgets/retro_widgets.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final ApiService _apiService = ApiService();
  final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final _searchController = TextEditingController();
  Timer? _debounce;

  bool _isLoading = true;
  bool _isLoadingMore = false;
  List<dynamic> _transactions = [];
  List<dynamic> _categories = [];
  int _currentPage = 1;
  int _lastPage = 1;

  // Filters
  String _searchQuery = '';
  String _selectedType = ''; // '', 'income', 'expense'
  int? _selectedCategoryId;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    AppDataBus().categoriesVersion.addListener(_onCategoriesExternalChange);
    AppDataBus().transactionsVersion.addListener(_onTransactionsExternalChange);
    _loadInitialData();
  }

  @override
  void dispose() {
    AppDataBus().categoriesVersion.removeListener(_onCategoriesExternalChange);
    AppDataBus().transactionsVersion.removeListener(_onTransactionsExternalChange);
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onCategoriesExternalChange() {
    if (mounted) _loadInitialData();
  }

  void _onTransactionsExternalChange() {
    if (mounted) _fetchTransactions(reset: true);
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (_searchQuery != _searchController.text) {
        setState(() {
          _searchQuery = _searchController.text;
        });
        _fetchTransactions(reset: true);
      }
    });
    setState(() {}); // Rebuild instantly for suffixIcon visibility
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final cats = await _apiService.getCategories();
      _categories = cats;
      await _fetchTransactions(reset: true);
    } catch (e) {
      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchTransactions({bool reset = false}) async {
    if (reset) {
      _currentPage = 1;
      _transactions = [];
    }

    final dateFromStr = _dateFrom != null ? DateFormat('yyyy-MM-dd').format(_dateFrom!) : null;
    final dateToStr = _dateTo != null ? DateFormat('yyyy-MM-dd').format(_dateTo!) : null;

    try {
      final data = await _apiService.getTransactions(
        dateFrom: dateFromStr,
        dateTo: dateToStr,
        categoryId: _selectedCategoryId,
        tipe: _selectedType,
        search: _searchQuery,
        page: _currentPage,
      );

      final paginatedList = data['data'] as List<dynamic>;
      _lastPage = data['last_page'] ?? 1;

      setState(() {
        _transactions.addAll(paginatedList);
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_currentPage >= _lastPage || _isLoadingMore) return;
    setState(() {
      _isLoadingMore = true;
      _currentPage++;
    });
    await _fetchTransactions();
  }

  void _showSnackbar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: RetroTextStyles.mono(color: RetroColors.white)),
        backgroundColor: isError ? RetroColors.red : RetroColors.green,
      ),
    );
  }

  // Dialogs
  void _openAddEditDialog({Map<String, dynamic>? transaction}) {
    final isEdit = transaction != null;
    final formKey = GlobalKey<FormState>();

    // Initial controllers
    final nominalController = TextEditingController(
      text: isEdit ? NumberFormat.decimalPattern('id').format(parseInt(transaction['nominal'])) : '',
    );
    final keteranganController = TextEditingController(
      text: isEdit ? transaction['keterangan'] ?? '' : '',
    );
    String type = isEdit ? transaction['tipe'] : 'expense';
    int? catId = isEdit ? (transaction['category'] != null ? transaction['category']['id'] : null) : null;
    DateTime selectedDate = isEdit ? DateTime.parse(transaction['tanggal']) : DateTime.now();

    // Make sure we have a category selected if adding
    if (catId == null && _categories.isNotEmpty) {
      // Find first category matching selected type
      catId = _categories.first['id'];
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Filter categories based on transaction type (or show all, our Laravel categories are universal)
            final filteredCats = _categories;

            return RetroDialog(
              title: isEdit ? 'Ubah Transaksi' : 'Tambah Transaksi',
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Transaction Type Selector (Tab-style)
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModalState(() => type = 'expense'),
                              child: Container(
                                height: 36,
                                decoration: BoxDecoration(
                                  color: type == 'expense' ? RetroColors.redLight : RetroColors.white,
                                  border: Border.all(color: RetroColors.black, width: 2),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'PENGELUARAN',
                                  style: RetroTextStyles.pixel(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: RetroColors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModalState(() => type = 'income'),
                              child: Container(
                                height: 36,
                                decoration: BoxDecoration(
                                  color: type == 'income' ? RetroColors.greenLight : RetroColors.white,
                                  border: Border.all(color: RetroColors.black, width: 2),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'PEMASUKAN',
                                  style: RetroTextStyles.pixel(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: RetroColors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Nominal
                      RetroTextField(
                        controller: nominalController,
                        labelText: 'Nominal (Rp)',
                        hintText: 'Contoh: 50.000',
                        keyboardType: TextInputType.number,
                        inputFormatters: [ThousandsFormatter()],
                        validator: (val) {
                          if (val == null || val.isEmpty) return 'Nominal harus diisi';
                          final cleanVal = val.replaceAll('.', '');
                          if (double.tryParse(cleanVal) == null) {
                            return 'Nominal tidak valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Category Dropdown (Retro styled)
                      Text(
                        'Kategori',
                        style: RetroTextStyles.mono(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: RetroColors.white,
                          border: Border.all(color: RetroColors.black, width: 3),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: catId,
                            isExpanded: true,
                            dropdownColor: RetroColors.cream,
                            style: RetroTextStyles.body(color: RetroColors.black),
                            items: filteredCats.map<DropdownMenuItem<int>>((cat) {
                              return DropdownMenuItem<int>(
                                value: cat['id'],
                                child: Text(cat['nama_kategori'].toString().toUpperCase()),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setModalState(() {
                                catId = val;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Date Selector
                      Text(
                        'Tanggal',
                        style: RetroTextStyles.mono(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setModalState(() {
                              selectedDate = picked;
                            });
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: RetroColors.white,
                            border: Border.all(color: RetroColors.black, width: 3),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('dd MMMM yyyy').format(selectedDate),
                                style: RetroTextStyles.body(fontSize: 15),
                              ),
                              const Icon(Icons.calendar_today, size: 18, color: RetroColors.black),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Keterangan
                      RetroTextField(
                        controller: keteranganController,
                        labelText: 'Keterangan (Opsional)',
                        hintText: 'Beli jajan di kantin',
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                RetroButton(
                  width: 90,
                  backgroundColor: RetroColors.grayLight,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'BATAL',
                    style: RetroTextStyles.mono(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                RetroButton(
                  width: 90,
                  backgroundColor: RetroColors.teal,
                  onPressed: () async {
                    if (!formKey.currentState!.validate() || catId == null) return;

                    try {
                      final nom = double.parse(nominalController.text.replaceAll('.', '').trim());
                      final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
                      final ket = keteranganController.text.trim();

                      if (isEdit) {
                        await _apiService.updateTransaction(
                          transaction['id'],
                          categoryId: catId!,
                          tanggal: dateStr,
                          nominal: nom,
                          tipe: type,
                          keterangan: ket,
                        );
                        _showSnackbar('Transaksi berhasil diperbarui!');
                      } else {
                        await _apiService.createTransaction(
                          categoryId: catId!,
                          tanggal: dateStr,
                          nominal: nom,
                          tipe: type,
                          keterangan: ket,
                        );
                        _showSnackbar('Transaksi baru ditambahkan!');
                      }
                      AppDataBus().notifyTransactionsChanged();
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    } catch (e) {
                      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
                    }
                  },
                  child: Text(
                    'SIMPAN',
                    style: RetroTextStyles.mono(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDelete(Map<String, dynamic> transaction) {
    showDialog(
      context: context,
      builder: (context) {
        return RetroDialog(
          title: 'Hapus Transaksi',
          content: Text(
            'Apakah Anda yakin ingin menghapus transaksi ini? Tindakan ini tidak bisa dibatalkan.',
            style: RetroTextStyles.body(),
          ),
          actions: [
            RetroButton(
              width: 90,
              backgroundColor: RetroColors.grayLight,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'BATAL',
                style: RetroTextStyles.mono(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            RetroButton(
              width: 90,
              backgroundColor: RetroColors.redLight,
              onPressed: () async {
                try {
                  await _apiService.deleteTransaction(transaction['id']);
                  _showSnackbar('Transaksi berhasil dihapus.');
                  AppDataBus().notifyTransactionsChanged();
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                } catch (e) {
                  _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
                }
              },
              child: Text(
                'HAPUS',
                style: RetroTextStyles.mono(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      appBar: RetroAppBar(
        title: 'Riwayat Transaksi',
        actions: [
          IconButton(
            icon: Icon(
              _showFilters ? Icons.filter_alt_off : Icons.filter_alt,
              color: RetroColors.white,
            ),
            onPressed: () {
              setState(() {
                _showFilters = !_showFilters;
              });
            },
          ),
        ],
      ),
      body: RetroBackground(
        child: Column(
          children: [
            // Filter Panel
            if (_showFilters) _buildFilterPanel(),
      
            // Transactions Ledger
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _fetchTransactions(reset: true),
                child: _isLoading && _transactions.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(color: RetroColors.black),
                      )
                    : _transactions.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 80),
                              Center(
                                child: SizedBox(
                                  width: 260,
                                  child: RetroCard(
                                    child: Column(
                                      children: [
                                        const Icon(Icons.search_off, size: 48, color: RetroColors.grayDark),
                                        const SizedBox(height: 12),
                                        Text(
                                          'TRANSAKSI KOSONG',
                                          style: RetroTextStyles.pixel(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Tidak ada transaksi yang cocok.',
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
                        : NotificationListener<ScrollNotification>(
                            onNotification: (ScrollNotification scrollInfo) {
                              if (!_isLoadingMore &&
                                  scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
                                _loadMore();
                              }
                              return true;
                            },
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16.0),
                              itemCount: _transactions.length + (_isLoadingMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index == _transactions.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16.0),
                                    child: Center(
                                      child: CircularProgressIndicator(color: RetroColors.black),
                                    ),
                                  );
                                }
      
                                final tx = _transactions[index];
                                return _buildTransactionRow(tx);
                              },
                            ),
                          ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: RetroColors.yellow,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: RetroColors.black, width: 3),
          borderRadius: BorderRadius.circular(0), // Retro square button
        ),
        elevation: 4,
        onPressed: () => _openAddEditDialog(),
        child: const Icon(Icons.add, color: RetroColors.black, size: 28),
      ),
    );
  }

  Widget _buildFilterPanel() {
    return Container(
      decoration: const BoxDecoration(
        color: RetroColors.cream,
        border: Border(
          bottom: BorderSide(color: RetroColors.black, width: 3),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search bar
          RetroTextField(
            hintText: 'Cari transaksi...',
            prefixIcon: Icons.search,
            validator: null,
            controller: _searchController,
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                    },
                  )
                : null,
            maxLines: 1,
          ),
          const SizedBox(height: 12),

          // Tipe and Category Filter
          Row(
            children: [
              // Type dropdown
              Expanded(
                child: Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: RetroColors.white,
                    border: Border.all(color: RetroColors.black, width: 2),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedType,
                      isExpanded: true,
                      dropdownColor: RetroColors.cream,
                      style: RetroTextStyles.body(fontSize: 12),
                      items: const [
                        DropdownMenuItem(value: '', child: Text('SEMUA TIPE')),
                        DropdownMenuItem(value: 'income', child: Text('PEMASUKAN')),
                        DropdownMenuItem(value: 'expense', child: Text('PENGELUARAN')),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _selectedType = val ?? '';
                        });
                        _fetchTransactions(reset: true);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Category dropdown
              Expanded(
                child: Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: RetroColors.white,
                    border: Border.all(color: RetroColors.black, width: 2),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      value: _selectedCategoryId,
                      isExpanded: true,
                      dropdownColor: RetroColors.cream,
                      style: RetroTextStyles.body(fontSize: 12),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('SEMUA KATEGORI')),
                        ..._categories.map((c) {
                          return DropdownMenuItem<int?>(
                            value: c['id'],
                            child: Text(c['nama_kategori'].toString().toUpperCase()),
                          );
                        }),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _selectedCategoryId = val;
                        });
                        _fetchTransactions(reset: true);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Dates selection
          Row(
            children: [
              Expanded(
                child: _buildFilterDateButton(
                  _dateFrom,
                  'MULAI',
                  (date) => setState(() {
                    _dateFrom = date;
                    _fetchTransactions(reset: true);
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildFilterDateButton(
                  _dateTo,
                  'AKHIR',
                  (date) => setState(() {
                    _dateTo = date;
                    _fetchTransactions(reset: true);
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDateButton(DateTime? date, String label, Function(DateTime?) onSelected) {
    final hasDate = date != null;
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (picked != null) {
          onSelected(picked);
        }
      },
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: RetroColors.white,
          border: Border.all(color: RetroColors.black, width: 2),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                hasDate ? DateFormat('dd/MM/yyyy').format(date) : label,
                style: RetroTextStyles.mono(
                  fontSize: 11,
                  color: hasDate ? RetroColors.black : RetroColors.grayDark,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasDate)
              GestureDetector(
                onTap: () {
                  onSelected(null);
                },
                child: const Icon(Icons.close, size: 14),
              )
            else
              const Icon(Icons.calendar_month, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionRow(dynamic tx) {
    final double nominal = parseDouble(tx['nominal']);
    final String type = tx['tipe'] ?? 'expense';
    final isIncome = type == 'income';
    final String ket = tx['keterangan'] ?? '';
    final String date = tx['tanggal'] ?? '';

    // Category
    final category = tx['category'];
    final String catName = category != null ? category['nama_kategori'] : 'Lainnya';
    final String hexColor = category != null ? category['color'] : '#C0C0C0';
    Color catColor = RetroColors.gray;
    try {
      catColor = Color(int.parse(hexColor.replaceFirst('#', '0xff')));
    } catch (_) {}

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        decoration: BoxDecoration(
          color: RetroColors.paper,
          border: Border.all(color: RetroColors.black, width: 3),
          boxShadow: const [
            BoxShadow(
              color: RetroColors.black,
              offset: Offset(3, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: catColor,
                border: Border.all(color: RetroColors.black, width: 2.5),
              ),
              child: Center(
                child: getCategoryIcon(catName, size: 28),
              ),
            ),
            title: Text(
              ket.isEmpty ? catName.toUpperCase() : ket,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: RetroTextStyles.mono(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: Text(
              '$date | $catName',
              style: RetroTextStyles.body(fontSize: 11, color: RetroColors.grayDark),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${isIncome ? '+' : '-'}${currencyFormatter.format(nominal)}',
                  style: RetroTextStyles.pixel(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isIncome ? RetroColors.green : RetroColors.red,
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 20, color: RetroColors.black),
                  color: RetroColors.cream,
                  onSelected: (val) {
                    if (val == 'edit') {
                      _openAddEditDialog(transaction: tx);
                    } else if (val == 'delete') {
                      _confirmDelete(tx);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit, size: 16, color: RetroColors.black),
                          const SizedBox(width: 8),
                          Text('UBAH', style: RetroTextStyles.mono(fontSize: 12)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete, size: 16, color: RetroColors.red),
                          const SizedBox(width: 8),
                          Text('HAPUS', style: RetroTextStyles.mono(fontSize: 12, color: RetroColors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
