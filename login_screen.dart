import 'package:flutter/material.dart';
import 'package:med_remind_app/screens/navigation_container.dart';
import 'package:med_remind_app/services/backend_service.dart';
import 'package:med_remind_app/widgets/logo_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();
  final _backendService = BackendService();
  bool _isLoginMode = true;
  bool _isLoading = false;
  bool _passwordVisible = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  void _switchAuthMode() {
    _nameController.clear();
    _usernameController.clear();
    _emailController.clear();
    _passwordController.clear();

    setState(() {
      _isLoginMode = !_isLoginMode;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      if (_isLoginMode) {
        final success = await _backendService.loginUser(
            _emailController.text, _passwordController.text);
        if (mounted && success) {
          Navigator.of(context).pushReplacement(MaterialPageRoute(
              builder: (context) => const NavigationContainer()));
        } else if (mounted) {
          _showError('Email atau password salah.');
        }
      } else {
        final success = await _backendService.registerUser(
            _nameController.text,
            _usernameController.text,
            _emailController.text,
            _passwordController.text,
            "N/A");

        if (mounted && success) {
          _showError('Pendaftaran berhasil! Silakan masuk.', isError: false);
          _switchAuthMode();
        } else if (mounted) {
          _showError('Email atau username sudah digunakan.');
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LogoWidget(size: 50, color: null),
              const SizedBox(height: 40),
              Text(_isLoginMode ? 'Selamat Datang!' : 'Buat Akun Anda',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87)),
              const SizedBox(height: 8),
              Text(
                  _isLoginMode
                      ? 'Masuk dengan akun Anda'
                      : 'Hanya butuh beberapa langkah',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 32),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    if (!_isLoginMode)
                      TextFormField(
                          controller: _nameController,
                          decoration:
                              const InputDecoration(hintText: 'Nama Lengkap'),
                          validator: (v) => v!.isEmpty ? 'Wajib diisi' : null),
                    if (!_isLoginMode) const SizedBox(height: 16),
                    if (!_isLoginMode)
                      TextFormField(
                          controller: _usernameController,
                          decoration:
                              const InputDecoration(hintText: 'Username'),
                          validator: (v) => v!.isEmpty ? 'Wajib diisi' : null),
                    if (!_isLoginMode) const SizedBox(height: 16),
                    TextFormField(
                        // --- INI KUNCINYA (1) ---
                        key: ValueKey('email_$_isLoginMode'),
                        controller: _emailController,
                        decoration: const InputDecoration(hintText: 'Email'),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v!.isEmpty) return 'Wajib diisi';
                          if (!RegExp(r'\S+@\S+\.\S+').hasMatch(v)) {
                            return 'Format tidak valid';
                          }
                          return null;
                        }),
                    const SizedBox(height: 16),
                    TextFormField(
                        // --- INI KUNCINYA (2) ---
                        key: ValueKey('password_$_isLoginMode'),
                        controller: _passwordController,
                        obscureText: !_passwordVisible,
                        decoration: InputDecoration(
                            hintText: 'Password',
                            suffixIcon: IconButton(
                                icon: Icon(
                                    _passwordVisible
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                    color: Colors.grey),
                                onPressed: () => setState(() =>
                                    _passwordVisible = !_passwordVisible))),
                        validator: (v) =>
                            v!.length < 6 ? 'Min. 6 karakter' : null),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 3))
                    : Text(_isLoginMode ? 'Masuk' : 'Daftar'),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_isLoginMode ? 'Belum punya akun?' : 'Sudah punya akun?',
                      style: const TextStyle(color: Colors.grey)),
                  TextButton(
                    onPressed: _isLoading ? null : _switchAuthMode,
                    child: Text(
                        _isLoginMode ? 'Daftar Sekarang' : 'Masuk Sekarang'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
