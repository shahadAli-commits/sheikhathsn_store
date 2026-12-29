import 'package:flutter/material.dart';
import 'customer_shop_screen.dart';
import 'database_helper.dart';
import 'inventory_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // Normalize user input to an email address when '@' is omitted
  String _normalizeEmail(String raw) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.isEmpty) return '';
    return trimmed.contains('@') ? trimmed : '$trimmed@example.com';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _login() async {
    final email = _normalizeEmail(_emailCtrl.text);
    final password = _passwordCtrl.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showMessage(
        'Email address & password instruction: enter your email/name (@example.com is added if missing) and password.',
      );
      return;
    }

    setState(() => _isLoading = true);

    // Quick demo admin check before querying SQLite users table
    if (email == 'admin@example.com' && password == 'Admin@123') {
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const InventoryScreen()),
      );
      return;
    }

    final user = await DatabaseHelper.instance.loginUser(
      email: email,
      password: password,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (user == null) {
      _showMessage('Invalid email or password. Register first if you are new.');
      return;
    }

    final String role =
    (user[DatabaseHelper.colUserRole] ?? 'Customer').toString();
    final Widget destination = role == 'Admin'
        ? const InventoryScreen()
        : const CustomerShopScreen();

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  Future<void> _openRegister() async {
    final registeredEmail = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );

    if (!mounted || registeredEmail == null || registeredEmail.isEmpty) return;
    _emailCtrl.text = registeredEmail;
    _showMessage('Account ready for $registeredEmail. Enter password to log in.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SheikhathsnStore - Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _isLoading ? null : _login,
              child: Text(_isLoading ? 'Signing in...' : 'Login'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isLoading ? null : _openRegister,
              child: const Text('New user? Register'),
            ),
          ],
        ),
      ),
    );
  }
}
