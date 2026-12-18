import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/error_state.dart';
import '../../providers/auth_provider.dart';

/// Change name, phone and city. The email is tied to the account, so it is
/// shown but cannot be edited.
class EditProfileScreen extends StatefulWidget {
  /// True when signup was interrupted: there is no screen to go back to, and
  /// AuthGate opens the app once the details are saved.
  final bool finishing;

  const EditProfileScreen({super.key, this.finishing = false});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  String? _city;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _name = TextEditingController(text: user?.fullName ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
    _city = kCities.contains(user?.city) ? user?.city : null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearMessages();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await context.read<AuthProvider>().updateProfile(
          fullName: _name.text.trim(),
          phone: Validators.normalizePhone(_phone.text),
          city: _city!,
        );
    if (ok && !widget.finishing) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Profile updated.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(widget.finishing ? 'Finish your profile' : 'Edit profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                if (widget.finishing)
                  const InlineMessage(
                    text: 'Your account is ready, but some details are missing. Please add them to continue.',
                    isError: false,
                  ),
                AppTextField(
                  controller: _name,
                  label: 'Full name',
                  prefixIcon: Icons.person_outline,
                  validator: Validators.name,
                ),
                AppTextField(
                  label: 'Email (cannot be changed)',
                  initialValue: auth.user?.email ?? '',
                  prefixIcon: Icons.email_outlined,
                  enabled: false,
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
                if (auth.error != null) InlineMessage(text: auth.error!),
                const SizedBox(height: 6),
                AppButton(label: 'Save changes', onPressed: _save, loading: auth.busy),
                if (widget.finishing)
                  TextButton(
                    onPressed: auth.busy ? null : () => context.read<AuthProvider>().signOut(),
                    child: const Text('Use a different account'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
