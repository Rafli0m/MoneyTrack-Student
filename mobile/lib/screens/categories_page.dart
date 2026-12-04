import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/app_data_bus.dart';
import '../widgets/retro_widgets.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _categories = [];

  static const List<String> _presetColors = [
    '#4A90D9',
    '#FFD93D',
    '#E74C3C',
    '#27AE60',
    '#FF8C42',
    '#8B5CF6',
    '#14B8A6',
    '#EC4899',
  ];

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final data = await _apiService.getCategories();
      if (!mounted) return;
      setState(() {
        _categories = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
    }
  }

  void _showSnackbar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: RetroTextStyles.mono(color: RetroColors.white)),
        backgroundColor: isError ? RetroColors.red : RetroColors.green,
      ),
    );
  }

  Color _parseHexColor(String? hex) {
    try {
      final clean = (hex ?? '#6366f1').replaceFirst('#', '');
      return Color(int.parse('0xff$clean'));
    } catch (_) {
      return RetroColors.blue;
    }
  }

  void _openCategoryDialog({Map<String, dynamic>? category}) {
    final isEdit = category != null;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: isEdit ? (category['nama_kategori'] ?? '').toString() : '',
    );
    String selectedColor = isEdit
        ? (category['color'] ?? '#4A90D9').toString()
        : _presetColors.first;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return RetroDialog(
              title: isEdit ? 'Edit Kategori' : 'Kategori Baru',
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RetroTextField(
                      controller: nameController,
                      labelText: 'Nama Kategori',
                      hintText: 'Contoh: Nongkrong, Kost, Freelance',
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama kategori wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Pilih Warna',
                      style: RetroTextStyles.mono(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _presetColors.map((hex) {
                        final isPicked =
                            selectedColor.toUpperCase() == hex.toUpperCase();
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedColor = hex),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _parseHexColor(hex),
                              border: Border.all(
                                color: RetroColors.black,
                                width: isPicked ? 3.5 : 2,
                              ),
                              boxShadow: isPicked
                                  ? const [
                                      BoxShadow(
                                        color: RetroColors.black,
                                        offset: Offset(2, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: isPicked
                                ? const Icon(
                                    Icons.check,
                                    size: 18,
                                    color: RetroColors.white,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                RetroButton(
                  width: 90,
                  backgroundColor: RetroColors.grayLight,
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    'BATAL',
                    style: RetroTextStyles.mono(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                RetroButton(
                  width: 95,
                  backgroundColor: RetroColors.yellow,
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setModalState(() => isSaving = true);
                          try {
                            final name = nameController.text.trim();
                            if (isEdit) {
                              await _apiService.updateCategory(
                                parseInt(category['id']),
                                namaKategori: name,
                                color: selectedColor,
                              );
                            } else {
                              await _apiService.createCategory(
                                namaKategori: name,
                                color: selectedColor,
                              );
                            }
                            AppDataBus().notifyCategoriesChanged();
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            _showSnackbar(
                              isEdit
                                  ? 'Kategori berhasil diperbarui!'
                                  : 'Kategori baru berhasil ditambahkan!',
                            );
                            _fetchCategories();
                          } catch (e) {
                            setModalState(() => isSaving = false);
                            _showSnackbar(
                              e.toString().replaceAll('Exception: ', ''),
                              isError: true,
                            );
                          }
                        },
                  child: Text(
                    isSaving ? '...' : 'SIMPAN',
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

  void _confirmDelete(Map<String, dynamic> category) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return RetroDialog(
          title: 'Hapus Kategori',
          content: Text(
            'Hapus kategori "${category['nama_kategori']}"? Kategori yang masih memiliki transaksi tidak dapat dihapus.',
            style: RetroTextStyles.body(),
          ),
          actions: [
            RetroButton(
              width: 90,
              backgroundColor: RetroColors.grayLight,
              onPressed: () => Navigator.of(dialogContext).pop(),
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
                  await _apiService.deleteCategory(parseInt(category['id']));
                  AppDataBus().notifyCategoriesChanged();
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  _showSnackbar('Kategori berhasil dihapus.');
                  _fetchCategories();
                } catch (e) {
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  _showSnackbar(
                    e.toString().replaceAll('Exception: ', ''),
                    isError: true,
                  );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      appBar: RetroAppBar(
        title: 'Kelola Kategori',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            child: RetroButton(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              backgroundColor: RetroColors.yellow,
              onPressed: () => _openCategoryDialog(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add, size: 16, color: RetroColors.black),
                  const SizedBox(width: 4),
                  Text(
                    'BARU',
                    style: RetroTextStyles.mono(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: RetroBackground(
        child: RefreshIndicator(
          onRefresh: _fetchCategories,
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: RetroColors.black),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index] as Map<String, dynamic>;
                    final bool isDefault =
                        cat['is_default'] == true || cat['user_id'] == null;
                    final String name =
                        (cat['nama_kategori'] ?? 'Lainnya').toString();
                    final int txCount = parseInt(cat['transactions_count']);
                    final Color color = _parseHexColor(cat['color']?.toString());

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RetroCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: color,
                                border: Border.all(
                                  color: RetroColors.black,
                                  width: 2.5,
                                ),
                              ),
                              child: getCategoryIcon(name, size: 28),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: RetroTextStyles.pixel(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$txCount transaksi',
                                    style: RetroTextStyles.mono(
                                      fontSize: 11,
                                      color: RetroColors.grayDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isDefault)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: RetroColors.grayLight,
                                  border: Border.all(
                                    color: RetroColors.black,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  'BAWAAN',
                                  style: RetroTextStyles.mono(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            else
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      size: 20,
                                      color: RetroColors.blueDark,
                                    ),
                                    onPressed: () =>
                                        _openCategoryDialog(category: cat),
                                    tooltip: 'Edit',
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                      color: RetroColors.red,
                                    ),
                                    onPressed: () => _confirmDelete(cat),
                                    tooltip: 'Hapus',
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
