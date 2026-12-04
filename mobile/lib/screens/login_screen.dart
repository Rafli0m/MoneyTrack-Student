import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/retro_widgets.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isRegister = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final api = ApiService();
      if (_isRegister) {
        await api.register(
          _nameController.text.trim(),
          _emailController.text.trim(),
          _passwordController.text,
        );
      } else {
        await api.login(
          _emailController.text.trim(),
          _passwordController.text,
        );
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainShell()),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showBaseUrlConfig() {
    final controller = TextEditingController(text: ApiService().baseUrl);
    showDialog(
      context: context,
      builder: (context) {
        return RetroDialog(
          title: 'Konfigurasi API',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RetroTextField(
                controller: controller,
                labelText: 'Base URL API',
                hintText: 'http://10.0.2.2:8000/api',
              ),
              const SizedBox(height: 12),
              Text(
                'Gunakan http://10.0.2.2:8000/api untuk emulator Android. Gunakan IP komputer Anda untuk HP fisik.',
                style: RetroTextStyles.body(fontSize: 12, color: RetroColors.grayDark),
              ),
            ],
          ),
          actions: [
            RetroButton(
              width: 100,
              backgroundColor: RetroColors.grayLight,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'BATAL',
                style: RetroTextStyles.mono(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            RetroButton(
              width: 100,
              backgroundColor: RetroColors.teal,
              onPressed: () async {
                await ApiService().setBaseUrl(controller.text.trim());
                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Base URL berhasil diubah!',
                        style: RetroTextStyles.mono(color: RetroColors.white),
                      ),
                      backgroundColor: RetroColors.green,
                    ),
                  );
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      appBar: RetroAppBar(
        title: 'MONEYTRACK',
        actions: [
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.settings, color: RetroColors.white),
              onPressed: _showBaseUrlConfig,
            ),
        ],
      ),
      body: RetroBackground(
        child: Stack(
          children: [
            const Positioned.fill(child: RetroStarField()),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Retro arcade branding
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: RetroColors.yellow,
                          border: Border.all(color: RetroColors.black, width: 3),
                          boxShadow: const [
                            BoxShadow(
                              color: RetroColors.black,
                              offset: Offset(4, 4),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset('assets/images/logo.png', height: 36, width: 36, fit: BoxFit.contain),
                            const SizedBox(width: 8),
                            Text(
                              'MONEYTRACK',
                              style: RetroTextStyles.pixel(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: RetroColors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Retro 90s Savings System',
                        style: RetroTextStyles.mono(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: RetroColors.dark,
                        ),
                      ),
                      const SizedBox(height: 28),
                      // Card for form using RetroWindow with double shadow
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: RetroWindow(
                          title: '🔐 AUTHENTICATION_GATEWAY.EXE',
                          useDoubleShadow: true,
                          shadowOffset: 6,
                          icon: Image.asset('assets/images/logo.png', height: 16, width: 16, fit: BoxFit.contain),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  _isRegister ? 'BUAT AKUN BARU' : 'SILAHKAN MASUK',
                                  style: RetroTextStyles.mono(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 20),
                                if (_errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: RetroColors.redLight,
                                      border: Border.all(color: RetroColors.black, width: 2),
                                    ),
                                    child: Text(
                                      _errorMessage!,
                                      style: RetroTextStyles.body(
                                        fontSize: 14,
                                        color: RetroColors.black,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                if (_isRegister) ...[
                                  RetroTextField(
                                    controller: _nameController,
                                    labelText: 'Nama Lengkap',
                                    hintText: 'Masukkan nama lengkap',
                                    prefixIcon: Icons.person,
                                    validator: (val) =>
                                        val == null || val.isEmpty ? 'Nama harus diisi' : null,
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                RetroTextField(
                                  controller: _emailController,
                                  labelText: 'Alamat Email',
                                  hintText: 'nama@domain.com',
                                  prefixIcon: Icons.email,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (val) {
                                    if (val == null || val.isEmpty) return 'Email harus diisi';
                                    if (!val.contains('@')) return 'Format email salah';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                RetroTextField(
                                  controller: _passwordController,
                                  labelText: 'Kata Sandi',
                                  hintText: '******',
                                  prefixIcon: Icons.lock,
                                  obscureText: true,
                                  validator: (val) {
                                    if (val == null || val.isEmpty) return 'Password harus diisi';
                                    if (_isRegister && val.length < 6) {
                                      return 'Password minimal 6 karakter';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 24),
                                RetroButton(
                                  backgroundColor: _isRegister ? RetroColors.teal : RetroColors.yellow,
                                  onPressed: _isLoading ? null : _submit,
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 3,
                                            color: RetroColors.black,
                                          ),
                                        )
                                      : Text(
                                          _isRegister ? 'DAFTAR AKUN' : 'MASUK SEKARANG',
                                          style: RetroTextStyles.pixel(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: RetroColors.black,
                                          ),
                                        ),
                                ),
                                const SizedBox(height: 16),
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _isRegister = !_isRegister;
                                      _errorMessage = null;
                                    });
                                  },
                                  child: Text(
                                    _isRegister
                                        ? 'Sudah punya akun? Masuk disini'
                                        : 'Belum punya akun? Daftar gratis',
                                    style: RetroTextStyles.mono(
                                      fontSize: 13,
                                      color: RetroColors.blueDark,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
