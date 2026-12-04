import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../widgets/retro_widgets.dart';

class SavingsHistoryPage extends StatefulWidget {
  const SavingsHistoryPage({super.key});

  @override
  State<SavingsHistoryPage> createState() => _SavingsHistoryPageState();
}

class _SavingsHistoryPageState extends State<SavingsHistoryPage> {
  final ApiService _apiService = ApiService();
  final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  bool _isLoading = true;
  List<dynamic> _achievedGoals = [];

  @override
  void initState() {
    super.initState();
    _fetchHistoryGoals();
  }

  Future<void> _fetchHistoryGoals() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final goals = await _apiService.getSavingGoals();
      setState(() {
        // Only keep achieved goals
        _achievedGoals = goals.where((g) => g['status'] == 'achieved').toList();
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

  void _confirmDelete(dynamic goal) {
    showDialog(
      context: context,
      builder: (context) {
        return RetroDialog(
          title: 'HAPUS RIWAYAT',
          content: Text(
            'Apakah Anda yakin ingin menghapus riwayat celengan "${goal['nama_goal']}"?',
            style: RetroTextStyles.body(),
          ),
          actions: [
            RetroButton(
              width: 90,
              backgroundColor: RetroColors.grayLight,
              onPressed: () => Navigator.of(context).pop(),
              child: Text('BATAL', style: RetroTextStyles.mono(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            RetroButton(
              width: 90,
              backgroundColor: RetroColors.redLight,
              onPressed: () async {
                try {
                  await _apiService.deleteSavingGoal(goal['id']);
                  _showSnackbar('Riwayat celengan berhasil dihapus.');
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    _fetchHistoryGoals();
                  }
                } catch (e) {
                  _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
                }
              },
              child: Text('HAPUS', style: RetroTextStyles.mono(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  String _getCompletedDate(dynamic goal) {
    try {
      final dateStr = goal['updated_at'] ?? goal['target_tanggal'] ?? '';
      final parsed = DateTime.parse(dateStr).toLocal();
      return DateFormat('dd MMMM yyyy').format(parsed);
    } catch (_) {
      return goal['target_tanggal'] ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      appBar: const RetroAppBar(title: 'Riwayat Celengan'),
      body: RetroBackground(
        child: RefreshIndicator(
          onRefresh: _fetchHistoryGoals,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Page Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RIWAYAT CELENGAN',
                            style: RetroTextStyles.pixel(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: RetroColors.black,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Daftar impian yang telah sukses dicapai!',
                            style: RetroTextStyles.body(fontSize: 11, color: RetroColors.grayDark),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    RetroButton(
                      width: 90,
                      backgroundColor: RetroColors.grayLight,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.arrow_back, size: 12, color: RetroColors.black),
                          const SizedBox(width: 4),
                          Text(
                            'KEMBALI',
                            style: RetroTextStyles.mono(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: DashedDivider(color: RetroColors.grayDark),
              ),
              const SizedBox(height: 12),
              
              // Goals List or Loading / Empty States
              Expanded(
                child: _isLoading && _achievedGoals.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(color: RetroColors.black),
                      )
                    : _achievedGoals.isEmpty
                        ? ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              const SizedBox(height: 40),
                              Center(
                                child: SizedBox(
                                  width: 280,
                                  child: RetroCard(
                                    backgroundColor: RetroColors.cream,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: RetroColors.yellow,
                                            border: Border.all(color: RetroColors.black, width: 3),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: RetroColors.black,
                                                offset: Offset(2, 2),
                                                blurRadius: 0,
                                              )
                                            ]
                                          ),
                                          child: const Icon(Icons.emoji_events, size: 36, color: RetroColors.black),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'BELUM ADA RIWAYAT',
                                          style: RetroTextStyles.pixel(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Celengan yang sudah terkumpul 100% akan masuk ke halaman ini. Ayo semangat menabung!',
                                          style: RetroTextStyles.body(fontSize: 12),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 16),
                                        RetroButton(
                                          width: 180,
                                          backgroundColor: RetroColors.yellow,
                                          onPressed: () => Navigator.of(context).pop(),
                                          child: Text(
                                            '▶ MENABUNG SEKARANG',
                                            style: RetroTextStyles.mono(fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: _achievedGoals.length,
                            itemBuilder: (context, index) {
                              final goal = _achievedGoals[index];
                              return _buildHistoryCard(goal);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard(dynamic goal) {
    final double collected = parseDouble(goal['terkumpul_nominal']);
    final String name = goal['nama_goal'] ?? '';
    final String note = goal['keterangan'] ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: RetroCard(
        backgroundColor: const Color(0xffFFFDF5),
        borderWidth: 3,
        shadowOffset: 4,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Card Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.toUpperCase(),
                        style: RetroTextStyles.pixel(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: RetroColors.green,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xffE8F5E9),
                          border: Border.all(color: RetroColors.black, width: 1.5),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text(
                          'TERCAPAI!',
                          style: RetroTextStyles.mono(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: RetroColors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Delete button
                GestureDetector(
                  onTap: () => _confirmDelete(goal),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: RetroColors.white,
                      border: Border.all(color: RetroColors.black, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: RetroColors.black,
                          offset: Offset(1.5, 1.5),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.delete_outline, size: 14, color: RetroColors.red),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Note
            if (note.isNotEmpty) ...[
              Text(
                note,
                style: RetroTextStyles.body(fontSize: 12, color: RetroColors.grayDark),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
            ],

            // Progress Section
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'PROGRESS',
                      style: RetroTextStyles.body(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: RetroColors.grayDark,
                      ),
                    ),
                    Text(
                      '100%',
                      style: RetroTextStyles.pixel(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: RetroColors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const RetroProgressBar(
                  progress: 1.0,
                  activeColor: RetroColors.green,
                  activeColorLight: RetroColors.greenLight,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Nominal details
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DANA TERKUMPUL',
                      style: RetroTextStyles.body(fontSize: 10, color: RetroColors.grayDark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currencyFormatter.format(collected),
                      style: RetroTextStyles.pixel(fontSize: 18, color: RetroColors.green, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'TANGGAL SELESAI',
                      style: RetroTextStyles.body(fontSize: 10, color: RetroColors.grayDark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getCompletedDate(goal),
                      style: RetroTextStyles.mono(fontSize: 11, fontWeight: FontWeight.bold, color: RetroColors.grayDark),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Decorative footer banner
            const DashedDivider(color: RetroColors.green),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.emoji_events, size: 12, color: RetroColors.green),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'CELENGAN BERHASIL DISELESAIKAN!',
                    style: RetroTextStyles.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: RetroColors.green,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
