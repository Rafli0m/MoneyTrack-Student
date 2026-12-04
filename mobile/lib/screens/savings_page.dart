import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../widgets/retro_widgets.dart';
import 'savings_history_page.dart';

class SavingsPage extends StatefulWidget {
  const SavingsPage({super.key});

  @override
  State<SavingsPage> createState() => _SavingsPageState();
}

class _SavingsPageState extends State<SavingsPage> {
  final ApiService _apiService = ApiService();
  final currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  bool _isLoading = true;
  List<dynamic> _goals = [];
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _initStreak();
    _fetchGoals();
  }

  Future<void> _initStreak() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastDateStr = prefs.getString('moneytrack_last_saving_date');
      final currentStreak = prefs.getInt('moneytrack_saving_streak') ?? 0;

      if (lastDateStr != null) {
        final lastDate = DateTime.parse(lastDateStr);
        final today = DateTime.now();
        final todayDateOnly = DateTime(today.year, today.month, today.day);
        final lastDateOnly = DateTime(
          lastDate.year,
          lastDate.month,
          lastDate.day,
        );
        final diff = todayDateOnly.difference(lastDateOnly).inDays;

        if (diff > 1) {
          // Streak broken (more than 1 day missed)
          setState(() {
            _streak = 0;
          });
          await prefs.setInt('moneytrack_saving_streak', 0);
        } else {
          setState(() {
            _streak = currentStreak;
          });
        }
      } else {
        setState(() {
          _streak = 0;
        });
      }
    } catch (_) {
      // SharedPreferences error fallback
    }
  }

  Future<void> _updateSavingStreak() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final lastDateStr = prefs.getString('moneytrack_last_saving_date');
      int newStreak = 1;

      if (lastDateStr != null) {
        final lastDate = DateTime.parse(lastDateStr);
        final today = DateTime.now();
        final todayDateOnly = DateTime(today.year, today.month, today.day);
        final lastDateOnly = DateTime(
          lastDate.year,
          lastDate.month,
          lastDate.day,
        );
        final diff = todayDateOnly.difference(lastDateOnly).inDays;
        final currentStreak = prefs.getInt('moneytrack_saving_streak') ?? 0;

        if (diff == 0) {
          newStreak = currentStreak > 0 ? currentStreak : 1;
        } else if (diff == 1) {
          newStreak = currentStreak + 1;
        } else {
          newStreak = 1;
        }
      }

      await prefs.setString('moneytrack_last_saving_date', todayStr);
      await prefs.setInt('moneytrack_saving_streak', newStreak);
      setState(() {
        _streak = newStreak;
      });
    } catch (_) {
      // SharedPreferences error fallback
    }
  }

  Future<void> _fetchGoals() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final goals = await _apiService.getSavingGoals();
      setState(() {
        _goals = goals;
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
        content: Text(
          msg,
          style: RetroTextStyles.mono(color: RetroColors.white),
        ),
        backgroundColor: isError ? RetroColors.red : RetroColors.green,
      ),
    );
  }

  void _showShareStreakDialog() {
    final message =
        'Hari ini aku menabung lagi di MoneyTrack! Streak menabungku sekarang 🔥 $_streak Hari berturut-turut! Yuk, mulai kelola keuanganmu secara mandiri! 💰✨';
    showDialog(
      context: context,
      builder: (context) {
        return RetroDialog(
          title: '🔥 SHARE_STREAK.EXE',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: RetroColors.black,
                  border: Border.all(color: RetroColors.black, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: RetroColors.black,
                      offset: Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                child: Column(
                  children: [
                    Text(
                      'MONEYTRACK SYSTEM',
                      style: RetroTextStyles.pixel(
                        fontSize: 20,
                        color: RetroColors.yellow,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const DashedDivider(
                      color: RetroColors.yellow,
                      thickness: 1.5,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '🔥 $_streak HARI',
                      style: RetroTextStyles.pixel(
                        fontSize: 40,
                        color: RetroColors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'SAVING STREAK ACTIVE!',
                      style: RetroTextStyles.pixel(
                        fontSize: 16,
                        color: RetroColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '"Satu koin sehari, langkah nyata menuju masa depan yang mandiri."',
                      style: RetroTextStyles.mono(
                        fontSize: 10,
                        color: RetroColors.gray,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              RetroButton(
                backgroundColor: RetroColors.yellow,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: message));
                  Navigator.of(context).pop();
                  _showSnackbar(
                    'Teks streak disalin ke clipboard! Silakan paste di WhatsApp.',
                  );
                },
                child: Text(
                  '📸 SALIN TEKS STREAK',
                  style: RetroTextStyles.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            RetroButton(
              width: 80,
              backgroundColor: RetroColors.grayLight,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'TUTUP',
                style: RetroTextStyles.mono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Modals
  void _openAddEditGoalDialog({Map<String, dynamic>? goal}) {
    final isEdit = goal != null;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(
      text: isEdit ? goal['nama_goal'] : '',
    );
    final targetController = TextEditingController(
      text: isEdit
          ? NumberFormat.decimalPattern(
              'id',
            ).format(parseInt(goal['target_nominal']))
          : '',
    );
    final currentController = TextEditingController(
      text: isEdit
          ? NumberFormat.decimalPattern(
              'id',
            ).format(parseInt(goal['terkumpul_nominal']))
          : '0',
    );
    final notesController = TextEditingController(
      text: isEdit ? goal['keterangan'] ?? '' : '',
    );
    DateTime selectedDate = isEdit
        ? DateTime.parse(goal['target_tanggal'])
        : DateTime.now().add(const Duration(days: 30));

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return RetroDialog(
              title: isEdit ? 'Ubah Target' : 'Target Baru',
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      RetroTextField(
                        controller: nameController,
                        labelText: 'Nama Target',
                        hintText: 'Beli Konsol Game, Laptop Baru...',
                        validator: (val) => val == null || val.isEmpty
                            ? 'Nama target harus diisi'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      RetroTextField(
                        controller: targetController,
                        labelText: 'Target Nominal (Rp)',
                        hintText: 'Contoh: 1.500.000',
                        keyboardType: TextInputType.number,
                        inputFormatters: [ThousandsFormatter()],
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return 'Target nominal harus diisi';
                          }
                          final cleanVal = val.replaceAll('.', '');
                          if (double.tryParse(cleanVal) == null) {
                            return 'Target nominal tidak valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      if (!isEdit) ...[
                        RetroTextField(
                          controller: currentController,
                          labelText: 'Terkumpul Awal (Rp) - Opsional',
                          hintText: '0',
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandsFormatter()],
                          validator: (val) {
                            if (val == null || val.isEmpty) return null;
                            final cleanVal = val.replaceAll('.', '');
                            if (double.tryParse(cleanVal) == null) {
                              return 'Nominal tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        'Target Tanggal',
                        style: RetroTextStyles.mono(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365 * 5),
                            ),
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
                            border: Border.all(
                              color: RetroColors.black,
                              width: 3,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('dd MMMM yyyy').format(selectedDate),
                                style: RetroTextStyles.body(fontSize: 15),
                              ),
                              const Icon(
                                Icons.calendar_today,
                                size: 18,
                                color: RetroColors.black,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      RetroTextField(
                        controller: notesController,
                        labelText: 'Catatan Tambahan',
                        hintText: 'Menabung Rp 50.000 per minggu...',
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
                    style: RetroTextStyles.mono(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                RetroButton(
                  width: 90,
                  backgroundColor: RetroColors.teal,
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    try {
                      final name = nameController.text.trim();
                      final target = double.parse(
                        targetController.text.replaceAll('.', '').trim(),
                      );
                      final current = double.parse(
                        currentController.text.replaceAll('.', '').trim(),
                      );
                      final notes = notesController.text.trim();
                      final dateStr = DateFormat(
                        'yyyy-MM-dd',
                      ).format(selectedDate);

                      if (isEdit) {
                        final response = await _apiService.updateSavingGoal(
                          goal['id'],
                          namaGoal: name,
                          targetNominal: target,
                          terkumpulNominal: parseDouble(
                            goal['terkumpul_nominal'],
                          ),
                          targetTanggal: dateStr,
                          keterangan: notes,
                        );
                        setState(() {
                          final idx = _goals.indexWhere(
                            (g) => g['id'] == goal['id'],
                          );
                          if (idx != -1) {
                            _goals[idx] = response;
                          }
                        });
                        if (mounted) {
                          _showSnackbar('Target tabungan berhasil diperbarui!');
                        }
                      } else {
                        final response = await _apiService.createSavingGoal(
                          namaGoal: name,
                          targetNominal: target,
                          terkumpulNominal: current,
                          targetTanggal: dateStr,
                          keterangan: notes,
                        );
                        setState(() {
                          _goals.add(response);
                        });
                        if (mounted) {
                          _showSnackbar(
                            'Target tabungan baru berhasil dibuat!',
                          );
                        }
                        if (current > 0) {
                          _updateSavingStreak();
                        }
                      }

                      if (context.mounted) {
                        Navigator.of(context).pop();
                        _fetchGoals();
                      }
                    } catch (e) {
                      if (mounted) {
                        _showSnackbar(
                          e.toString().replaceAll('Exception: ', ''),
                          isError: true,
                        );
                      }
                    }
                  },
                  child: Text(
                    'SIMPAN',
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
      },
    );
  }

  void _openAddWithdrawFundsDialog(dynamic goal, {required bool isAdd}) {
    final formKey = GlobalKey<FormState>();
    final nominalController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return RetroDialog(
          title: isAdd ? 'Celengan Masuk' : 'Tarik Celengan',
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isAdd
                      ? 'Masukkan nominal uang yang ditabung ke celengan "${goal['nama_goal']}"'
                      : 'Masukkan nominal uang yang ditarik dari celengan "${goal['nama_goal']}"',
                  style: RetroTextStyles.body(),
                ),
                const SizedBox(height: 16),
                RetroTextField(
                  controller: nominalController,
                  labelText: 'Nominal (Rp)',
                  hintText: 'Contoh: 10.000',
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsFormatter()],
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return 'Nominal tidak valid';
                    }
                    final cleanVal = val.replaceAll('.', '');
                    if (double.tryParse(cleanVal) == null) {
                      return 'Nominal tidak valid';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            RetroButton(
              width: 90,
              backgroundColor: RetroColors.grayLight,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'BATAL',
                style: RetroTextStyles.mono(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            RetroButton(
              width: 90,
              backgroundColor: isAdd
                  ? RetroColors.greenLight
                  : RetroColors.orange,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  final nom = double.parse(
                    nominalController.text.replaceAll('.', '').trim(),
                  );
                  if (isAdd) {
                    final response = await _apiService.addFunds(
                      goal['id'],
                      nom,
                    );
                    _updateSavingStreak();

                    setState(() {
                      final idx = _goals.indexWhere(
                        (g) => g['id'] == goal['id'],
                      );
                      if (idx != -1) {
                        _goals[idx] = response;
                      }
                    });

                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }

                    final double target = parseDouble(goal['target_nominal']);
                    if (response['status'] == 'achieved' &&
                        goal['status'] != 'achieved') {
                      if (context.mounted) {
                        showDialog(
                          context: context,
                          builder: (context) {
                            return RetroDialog(
                              title: 'TARGET TERCAPAI!',
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/images/trophy.png',
                                    width: 64,
                                    height: 64,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, err, st) =>
                                        const Icon(
                                          Icons.emoji_events,
                                          size: 64,
                                          color: RetroColors.yellow,
                                        ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Selamat! Tabunganmu untuk "${goal['nama_goal']}" senilai ${currencyFormatter.format(target)} telah terkumpul!',
                                    style: RetroTextStyles.body(fontSize: 13),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                              actions: [
                                RetroButton(
                                  width: 90,
                                  backgroundColor: RetroColors.yellow,
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: Text(
                                    'YEAY!',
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
                      }
                    } else {
                      if (mounted) {
                        _showSnackbar(
                          'Berhasil menabung ${currencyFormatter.format(nom)}!',
                        );
                      }
                    }
                  } else {
                    final response = await _apiService.withdrawFunds(
                      goal['id'],
                      nom,
                    );
                    setState(() {
                      final idx = _goals.indexWhere(
                        (g) => g['id'] == goal['id'],
                      );
                      if (idx != -1) {
                        _goals[idx] = response;
                      }
                    });

                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                    if (mounted) {
                      _showSnackbar(
                        'Berhasil menarik ${currencyFormatter.format(nom)} dari celengan.',
                      );
                    }
                  }

                  _fetchGoals();
                } catch (e) {
                  if (mounted) {
                    _showSnackbar(
                      e.toString().replaceAll('Exception: ', ''),
                      isError: true,
                    );
                  }
                }
              },
              child: Text(
                isAdd ? 'TABUNG' : 'TARIK',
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
  }

  void _confirmDelete(dynamic goal) {
    showDialog(
      context: context,
      builder: (context) {
        return RetroDialog(
          title: 'Hapus Target',
          content: Text(
            'Apakah Anda yakin ingin menghapus target tabungan "${goal['nama_goal']}"?',
            style: RetroTextStyles.body(),
          ),
          actions: [
            RetroButton(
              width: 90,
              backgroundColor: RetroColors.grayLight,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'BATAL',
                style: RetroTextStyles.mono(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            RetroButton(
              width: 90,
              backgroundColor: RetroColors.redLight,
              onPressed: () async {
                try {
                  await _apiService.deleteSavingGoal(goal['id']);
                  setState(() {
                    _goals.removeWhere((g) => g['id'] == goal['id']);
                  });
                  if (mounted) {
                    _showSnackbar('Target tabungan berhasil dihapus.');
                  }
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    _fetchGoals();
                  }
                } catch (e) {
                  if (mounted) {
                    _showSnackbar(
                      e.toString().replaceAll('Exception: ', ''),
                      isError: true,
                    );
                  }
                }
              },
              child: Text(
                'HAPUS',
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
  }

  int _calculateDaysLeft(String targetDateStr) {
    try {
      final targetDate = DateTime.parse(targetDateStr);
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      final targetDateOnly = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
      );
      return targetDateOnly.difference(todayDate).inDays;
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Filter goals
    final activeGoals = _goals.where((g) => g['status'] != 'achieved').toList();
    final achievedGoalsCount = _goals
        .where((g) => g['status'] == 'achieved')
        .length;
    final totalSaved = activeGoals.fold<double>(
      0.0,
      (sum, g) => sum + parseDouble(g['terkumpul_nominal']),
    );

    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      appBar: const RetroAppBar(title: 'Celengan Impian'),
      body: RetroBackground(
        child: RefreshIndicator(
          onRefresh: _fetchGoals,
          child: _isLoading && _goals.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: RetroColors.black),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 12.0,
                  ),
                  itemCount: activeGoals.isEmpty ? 3 : 2 + activeGoals.length,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      // Item 0: Header Section
                      return _buildHeaderSection();
                    } else if (index == 1) {
                      // Item 1: Stats Grid
                      return _buildStatsGrid(
                        activeGoals.length,
                        achievedGoalsCount,
                        totalSaved,
                      );
                    } else {
                      // Goals list items or Empty state
                      if (activeGoals.isEmpty) {
                        return _buildEmptyState();
                      } else {
                        final goal = activeGoals[index - 2];
                        return _buildGoalCard(goal);
                      }
                    }
                  },
                ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: RetroColors.yellow,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: RetroColors.black, width: 3),
          borderRadius: BorderRadius.circular(0),
        ),
        elevation: 4,
        onPressed: () => _openAddEditGoalDialog(),
        child: const Icon(Icons.add, color: RetroColors.black, size: 28),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CELENGAN IMPIAN',
                    style: RetroTextStyles.pixel(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: RetroColors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tentukan target dan mulai sisihkan uangmu!',
                    style: RetroTextStyles.body(
                      fontSize: 11,
                      color: RetroColors.grayDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              children: [
                RetroButton(
                  width: 90,
                  backgroundColor: RetroColors.grayLight,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SavingsHistoryPage(),
                      ),
                    ).then((_) => _fetchGoals());
                  },
                  child: Text(
                    '📜 RIWAYAT',
                    style: RetroTextStyles.mono(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                RetroButton(
                  width: 100,
                  backgroundColor: RetroColors.yellow,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  onPressed: () => _openAddEditGoalDialog(),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add, size: 14, color: RetroColors.black),
                      const SizedBox(width: 2),
                      Text(
                        'TARGET',
                        style: RetroTextStyles.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        const DashedDivider(color: RetroColors.grayDark),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildStatsGrid(
    int totalTarget,
    int achievedCount,
    double totalSaved,
  ) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  _buildStreakStatCard(),
                  const SizedBox(height: 12),
                  _buildStatCard(
                    'TERCAPAI',
                    achievedCount.toString(),
                    Icons.emoji_events_outlined,
                    const Color(0xffE8F5E9),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  _buildStatCard(
                    'TOTAL TARGET',
                    totalTarget.toString(),
                    Icons.track_changes,
                    const Color(0xffE3F2FD),
                  ),
                  const SizedBox(height: 12),
                  _buildStatCard(
                    'TERKUMPUL',
                    currencyFormatter.format(totalSaved),
                    Icons.savings_outlined,
                    const Color(0xffFFF3E0),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _buildStreakStatCard() {
    return RetroCard(
      backgroundColor: RetroColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(
            height: 50,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _streak > 0
                        ? RetroColors.yellow
                        : RetroColors.grayLight,
                    border: Border.all(color: RetroColors.black, width: 2.0),
                    boxShadow: const [
                      BoxShadow(
                        color: RetroColors.black,
                        offset: Offset(2.0, 2.0),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _streak > 0 ? '🔥' : '❄️',
                    style: const TextStyle(fontSize: 34),
                  ),
                ),
                if (_streak > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: GestureDetector(
                      onTap: _showShareStreakDialog,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: RetroColors.yellow,
                          border: Border.all(color: RetroColors.black, width: 1.5),
                          boxShadow: const [
                            BoxShadow(
                              color: RetroColors.black,
                              offset: Offset(1.5, 1.5),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Text(
                          'BAGIKAN',
                          style: RetroTextStyles.mono(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'STREAK MENABUNG',
                style: RetroTextStyles.body(
                  fontSize: 9,
                  color: RetroColors.grayDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  _streak > 0 ? '$_streak HARI' : 'BELUM AKTIF',
                  style: RetroTextStyles.pixel(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _streak > 0
                        ? RetroColors.orange
                        : RetroColors.grayDark,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color badgeColor,
  ) {
    return RetroCard(
      backgroundColor: RetroColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.center,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: badgeColor,
                border: Border.all(color: RetroColors.black, width: 2.0),
                boxShadow: const [
                  BoxShadow(
                    color: RetroColors.black,
                    offset: Offset(2.0, 2.0),
                    blurRadius: 0,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 34, color: RetroColors.black),
            ),
          ),
          const SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                label,
                style: RetroTextStyles.body(
                  fontSize: 9,
                  color: RetroColors.grayDark,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  value,
                  style: RetroTextStyles.pixel(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: RetroColors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SizedBox(
        width: 280,
        child: RetroCard(
          backgroundColor: RetroColors.cream,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/piggy.png',
                width: 64,
                height: 64,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.savings_outlined,
                  size: 64,
                  color: RetroColors.grayDark,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'BELUM ADA CELENGAN AKTIF',
                textAlign: TextAlign.center,
                style: RetroTextStyles.pixel(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Buat target tabungan barumu untuk memulai!',
                style: RetroTextStyles.body(fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              RetroButton(
                width: 160,
                backgroundColor: RetroColors.yellow,
                onPressed: () => _openAddEditGoalDialog(),
                child: Text(
                  'MULAI CELENGAN',
                  style: RetroTextStyles.mono(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoalCard(dynamic goal) {
    final double target = parseDouble(goal['target_nominal']);
    final double current = parseDouble(goal['terkumpul_nominal']);
    final double progress = target > 0
        ? (current / target).clamp(0.0, 1.0)
        : 0.0;
    final int percent = (progress * 100).round();
    final bool isAchieved = goal['status'] == 'achieved' || progress >= 1.0;
    final String name = goal['nama_goal'] ?? '';
    final String note = goal['keterangan'] ?? '';
    final String dateStr = goal['target_tanggal'] ?? '';
    final int daysLeft = _calculateDaysLeft(dateStr);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: RetroCard(
        backgroundColor: RetroColors.cream,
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
                          color: RetroColors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        decoration: BoxDecoration(
                          color: isAchieved
                              ? const Color(0xffE8F5E9)
                              : const Color(0xffF3E5F5),
                          border: Border.all(
                            color: RetroColors.black,
                            width: 1.5,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          isAchieved ? 'DONE!' : 'SAVING',
                          style: RetroTextStyles.mono(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: isAchieved
                                ? RetroColors.green
                                : RetroColors.purple,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Pencil and Trash action buttons
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _openAddEditGoalDialog(goal: goal),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: RetroColors.white,
                          border: Border.all(
                            color: RetroColors.black,
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: RetroColors.black,
                              offset: Offset(1.5, 1.5),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.edit,
                          size: 18,
                          color: RetroColors.black,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _confirmDelete(goal),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: RetroColors.white,
                          border: Border.all(
                            color: RetroColors.black,
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: RetroColors.black,
                              offset: Offset(1.5, 1.5),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: RetroColors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Note (Keterangan)
            if (note.isNotEmpty) ...[
              Text(
                note,
                style: RetroTextStyles.body(
                  fontSize: 12,
                  color: RetroColors.grayDark,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
            ],

            // Progress Bar Section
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
                      '$percent%',
                      style: RetroTextStyles.pixel(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isAchieved
                            ? RetroColors.green
                            : RetroColors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                RetroProgressBar(
                  progress: progress,
                  activeColor: isAchieved
                      ? RetroColors.green
                      : RetroColors.blue,
                  activeColorLight: isAchieved
                      ? RetroColors.greenLight
                      : RetroColors.blueLight,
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
                      'TERKUMPUL',
                      style: RetroTextStyles.body(
                        fontSize: 10,
                        color: RetroColors.grayDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currencyFormatter.format(current),
                      style: RetroTextStyles.pixel(
                        fontSize: 18,
                        color: isAchieved
                            ? RetroColors.green
                            : RetroColors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'TARGET',
                      style: RetroTextStyles.body(
                        fontSize: 10,
                        color: RetroColors.grayDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currencyFormatter.format(target),
                      style: RetroTextStyles.pixel(
                        fontSize: 18,
                        color: RetroColors.grayDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Days left countdown separated by dashed line
            const DashedDivider(color: RetroColors.gray),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 12,
                  color: RetroColors.grayDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isAchieved
                        ? 'Target selesai!'
                        : daysLeft > 0
                        ? '$daysLeft hari tersisa'
                        : daysLeft == 0
                        ? 'Hari terakhir!'
                        : 'Terlewat ${daysLeft.abs()} hari',
                    style: RetroTextStyles.body(
                      fontSize: 11,
                      color: RetroColors.grayDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Tabung and Tarik action buttons
            Row(
              children: [
                Expanded(
                  child: RetroButton(
                    backgroundColor: RetroColors.greenLight,
                    borderWidth: 2,
                    shadowOffset: 2,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    onPressed: isAchieved
                        ? null
                        : () => _openAddWithdrawFundsDialog(goal, isAdd: true),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.trending_up,
                          size: 14,
                          color: RetroColors.black,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'TABUNG',
                          style: RetroTextStyles.pixel(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RetroButton(
                    backgroundColor: RetroColors.orange,
                    borderWidth: 2,
                    shadowOffset: 2,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    onPressed: current <= 0
                        ? null
                        : () => _openAddWithdrawFundsDialog(goal, isAdd: false),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.trending_down,
                          size: 14,
                          color: RetroColors.black,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'TARIK',
                          style: RetroTextStyles.pixel(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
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
