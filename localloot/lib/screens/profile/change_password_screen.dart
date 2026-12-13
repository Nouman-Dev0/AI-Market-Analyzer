import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/error_state.dart';
import '../../providers/auth_provider.dart';

/// Old password, new password (same 8-character rule as signup), confirm.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearMessages();
    });
  }

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await context.read<AuthProvider>().changePassword(_old.text, _new.text);
    if (ok) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Password changed.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final eye = IconButton(
      icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
      onPressed: () => setState(() => _hide = !_hide),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: _old,
                  label: 'Current password',
                  prefixIcon: Icons.lock_outline,
                  obscureText: _hide,
                  suffix: eye,
                  validator: (v) => Validators.required(v, 'Current password'),
                ),
                AppTextField(
                  controller: _new,
                  label: 'New password (at least $kMinPasswordLength characters)',
                  prefixIcon: Icons.lock_reset,
                  obscureText: _hide,
                  validator: Validators.password,
                ),
                AppTextField(
                  controller: _confirm,
                  label: 'Confirm new password',
                  prefixIcon: Icons.lock_reset,
                  obscureText: _hide,
                  validator: Validators.confirmPassword(() => _new.text),
                ),
                if (auth.error != null) InlineMessage(text: auth.error!),
                const SizedBox(height: 6),
                AppButton(label: 'Change password', onPressed: _save, loading: auth.busy),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
