import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/error_state.dart';
import '../../providers/auth_provider.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _city;
  bool _hidePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearMessages();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthProvider>().signUp(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          phone: Validators.normalizePhone(_phone.text),
          city: _city!,
          password: _password.text,
        );
    if (!mounted) return;
    // Back to AuthGate, which now shows the "check your email" screen.
    if (ok) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Join $kAppName', style: AppTheme.heading(size: 26)),
                const SizedBox(height: 4),
                const Text('One account to buy and sell phones.'),
                const SizedBox(height: 20),
                AppTextField(
                  controller: _name,
                  label: 'Full name',
                  prefixIcon: Icons.person_outline,
                  validator: Validators.name,
                ),
                AppTextField(
                  controller: _email,
                  label: 'Email',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                AppTextField(
                  controller: _phone,
                  label: 'Phone number',
                  hint: '0300-1234567',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]'))],
                  validator: Validators.phone,
                ),
                AppDropdown(
                  label: 'City',
                  value: _city,
                  items: kCities,
                  validator: (v) => Validators.required(v, 'City'),
                  onChanged: (v) => setState(() => _city = v),
                ),
                AppTextField(
                  controller: _password,
                  label: 'Password (at least $kMinPasswordLength characters)',
                  prefixIcon: Icons.lock_outline,
                  obscureText: _hidePassword,
                  validator: Validators.password,
                  suffix: IconButton(
                    icon: Icon(_hidePassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                AppTextField(
                  controller: _confirm,
                  label: 'Confirm password',
                  prefixIcon: Icons.lock_outline,
                  obscureText: _hidePassword,
                  validator: Validators.confirmPassword(() => _password.text),
                ),
                if (auth.error != null) InlineMessage(text: auth.error!),
                const SizedBox(height: 6),
                AppButton(label: 'Sign up', onPressed: _signUp, loading: auth.busy),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
