import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/app_data_bus.dart';
import '../widgets/retro_widgets.dart';
import 'categories_page.dart';
import 'login_screen.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  bool _isSavingProfile = false;
  bool _isSavingSettings = false;
  bool _isSavingPassword = false;

  // Profile picture / avatar
  final ImagePicker _picker = ImagePicker();
  XFile? _pickedImage;
  String? _avatarUrl;

  // Profile forms
  final _profileFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  // Settings forms
  final _settingsFormKey = GlobalKey<FormState>();
  final _parentNameController = TextEditingController();
  final _parentPhoneController = TextEditingController();
  final _parentEmailController = TextEditingController();
  final _monthlyBudgetController = TextEditingController();

  // Password forms
  final _passwordFormKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _parentNameController.dispose();
    _parentPhoneController.dispose();
    _parentEmailController.dispose();
    _monthlyBudgetController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = await _apiService.getUser();
      final settings = await _apiService.getSettings();

      setState(() {
        _nameController.text = user['name'] ?? '';
        _emailController.text = user['email'] ?? '';
        _avatarUrl = user['avatar_url'];
        _pickedImage = null; // Clear picked image preview on refresh

        _parentNameController.text = settings['parent_name'] ?? 'Orang Tua';
        _parentPhoneController.text = settings['parent_phone'] ?? '';
        _parentEmailController.text = settings['parent_email'] ?? '';
        _monthlyBudgetController.text =
            NumberFormat.decimalPattern('id').format(parseInt(settings['monthly_budget']));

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

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _pickedImage = image;
        });
      }
    } catch (e) {
      _showSnackbar('Gagal mengambil gambar: $e', isError: true);
    }
  }

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    setState(() {
      _isSavingProfile = true;
    });
    try {
      final updatedUser = await _apiService.updateProfile(
        _nameController.text.trim(),
        _emailController.text.trim(),
        imagePath: _pickedImage?.path,
      );
      if (mounted) {
        setState(() {
          _avatarUrl = updatedUser['avatar_url'];
          _pickedImage = null; // Clear picked image preview as it has been uploaded
        });
      }
      AppDataBus().notifyProfileChanged();
      _showSnackbar('Profil berhasil diperbarui!');
    } catch (e) {
      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      setState(() {
        _isSavingProfile = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    if (!_settingsFormKey.currentState!.validate()) return;
    setState(() {
      _isSavingSettings = true;
    });
    try {
      final budget = double.tryParse(_monthlyBudgetController.text.replaceAll('.', '').trim()) ?? 0;
      await _apiService.updateSettings(
        parentName: _parentNameController.text.trim(),
        parentPhone: _parentPhoneController.text.trim(),
        parentEmail: _parentEmailController.text.trim(),
        monthlyBudget: budget,
      );
      AppDataBus().notifyProfileChanged();
      _showSnackbar('Pengaturan orang tua berhasil disimpan!');
    } catch (e) {
      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      setState(() {
        _isSavingSettings = false;
      });
    }
  }

  Future<void> _savePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;
    setState(() {
      _isSavingPassword = true;
    });
    try {
      await _apiService.changePassword(
        _currentPasswordController.text,
        _newPasswordController.text,
      );
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _showSnackbar('Kata sandi berhasil diubah!');
    } catch (e) {
      _showSnackbar(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      setState(() {
        _isSavingPassword = false;
      });
    }
  }

  void _logout() async {
    showDialog(
      context: context,
      builder: (context) {
        return RetroDialog(
          title: 'Keluar Aplikasi',
          content: Text(
            'Apakah Anda yakin ingin keluar dari akun Anda?',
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
                await _apiService.logout();
                if (context.mounted) {
                  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
              child: Text('KELUAR', style: RetroTextStyles.mono(fontSize: 12, fontWeight: FontWeight.bold)),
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
      appBar: const RetroAppBar(title: 'Pengaturan Profil'),
      body: RetroBackground(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: RetroColors.black),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Profile update form
                    RetroWindow(
                      title: '📁 USER_PROFILE.CFG',
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Form(
                          key: _profileFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Avatar selection & display
                              Center(
                                child: Stack(
                                  children: [
                                    Container(
                                      width: 100,
                                      height: 100,
                                      decoration: BoxDecoration(
                                        color: RetroColors.paper,
                                        border: Border.all(color: RetroColors.black, width: 3),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: RetroColors.black,
                                            offset: Offset(4, 4),
                                            blurRadius: 0,
                                          ),
                                        ],
                                      ),
                                      child: _pickedImage != null
                                          ? Image.file(
                                              File(_pickedImage!.path),
                                              fit: BoxFit.cover,
                                            )
                                          : (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                                              ? Image.network(
                                                  _avatarUrl!,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (context, error, stackTrace) {
                                                    return const Center(
                                                      child: Icon(Icons.broken_image, size: 40, color: RetroColors.grayDark),
                                                    );
                                                  },
                                                )
                                              : const Center(
                                                  child: Icon(Icons.person, size: 50, color: RetroColors.grayDark),
                                                ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: GestureDetector(
                                        onTap: _pickImage,
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: RetroColors.yellow,
                                            border: Border.all(color: RetroColors.black, width: 2.5),
                                          ),
                                          child: const Icon(
                                            Icons.edit,
                                            size: 16,
                                            color: RetroColors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              RetroTextField(
                                controller: _nameController,
                                labelText: 'Nama Pengguna',
                                hintText: 'Nama lengkap Anda',
                                validator: (val) => val == null || val.isEmpty ? 'Nama tidak boleh kosong' : null,
                              ),
                              const SizedBox(height: 16),
                              RetroTextField(
                                controller: _emailController,
                                labelText: 'Alamat Email',
                                hintText: 'Email Anda',
                                keyboardType: TextInputType.emailAddress,
                                validator: (val) =>
                                    val == null || val.isEmpty || !val.contains('@') ? 'Email tidak valid' : null,
                              ),
                              const SizedBox(height: 20),
                              RetroButton(
                                backgroundColor: RetroColors.yellow,
                                onPressed: _isSavingProfile ? null : _saveProfile,
                                child: _isSavingProfile
                                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: RetroColors.black))
                                    : Text('PERBARUI PROFIL', style: RetroTextStyles.pixel(fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
      
                    // Parent controls form
                    RetroWindow(
                      title: '📁 PARENT_WALI.INI',
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Form(
                          key: _settingsFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              RetroTextField(
                                controller: _parentNameController,
                                labelText: 'Nama Orang Tua / Wali',
                                hintText: 'Masukkan nama orang tua',
                                validator: (val) => val == null || val.isEmpty ? 'Nama orang tua wajib diisi' : null,
                              ),
                              const SizedBox(height: 16),
                              RetroTextField(
                                controller: _parentPhoneController,
                                labelText: 'No. WhatsApp Orang Tua',
                                hintText: 'Contoh: 081234567890',
                                keyboardType: TextInputType.phone,
                              ),
                              const SizedBox(height: 16),
                              RetroTextField(
                                controller: _parentEmailController,
                                labelText: 'Email Orang Tua',
                                hintText: 'orangtua@domain.com',
                                keyboardType: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 16),
                              RetroTextField(
                                controller: _monthlyBudgetController,
                                labelText: 'Batas Anggaran Bulanan (Rp)',
                                hintText: 'Limit pengeluaran sebulan',
                                keyboardType: TextInputType.number,
                                inputFormatters: [ThousandsFormatter()],
                                validator: (val) {
                                  if (val == null || val.isEmpty) return null;
                                  final cleanVal = val.replaceAll('.', '');
                                  if (double.tryParse(cleanVal) == null) {
                                    return 'Format anggaran salah';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              RetroButton(
                                backgroundColor: RetroColors.teal,
                                onPressed: _isSavingSettings ? null : _saveSettings,
                                child: _isSavingSettings
                                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: RetroColors.black))
                                    : Text('SIMPAN LIMIT & WALI', style: RetroTextStyles.pixel(fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
      
                    // Change password form
                    RetroWindow(
                      title: '🔑 PASSWORD_MANAGER.EXE',
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Form(
                          key: _passwordFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              RetroTextField(
                                controller: _currentPasswordController,
                                labelText: 'Kata Sandi Saat Ini',
                                hintText: '******',
                                obscureText: true,
                                validator: (val) => val == null || val.isEmpty ? 'Kata sandi saat ini wajib diisi' : null,
                              ),
                              const SizedBox(height: 16),
                              RetroTextField(
                                controller: _newPasswordController,
                                labelText: 'Kata Sandi Baru (Min. 6 Karakter)',
                                hintText: '******',
                                obscureText: true,
                                validator: (val) =>
                                    val == null || val.length < 6 ? 'Kata sandi minimal 6 karakter' : null,
                              ),
                              const SizedBox(height: 20),
                              RetroButton(
                                backgroundColor: RetroColors.orange,
                                onPressed: _isSavingPassword ? null : _savePassword,
                                child: _isSavingPassword
                                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: RetroColors.black))
                                    : Text('GANTI KATA SANDI', style: RetroTextStyles.pixel(fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Category Management Shortcut
                    RetroButton(
                      backgroundColor: RetroColors.yellow,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const CategoriesPage()),
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.category_outlined, color: RetroColors.black),
                          const SizedBox(width: 8),
                          Text(
                            'KELOLA KATEGORI',
                            style: RetroTextStyles.pixel(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Logout Button
                    RetroButton(
                      backgroundColor: RetroColors.redLight,
                      onPressed: _logout,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.logout, color: RetroColors.black),
                          const SizedBox(width: 8),
                          Text(
                            'KELUAR APLIKASI',
                            style: RetroTextStyles.pixel(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }
}
