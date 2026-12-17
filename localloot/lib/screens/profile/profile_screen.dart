
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/listing.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../providers/listing_provider.dart';
import '../../providers/order_provider.dart';
import '../orders/my_orders_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

/// Profile tab: who I am, a few numbers, shortcuts and Logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ListingProvider>().loadMyListings();
      if (kOrdersEnabled) context.read<OrderProvider>().load();
    });
  }

  Future<void> _about() {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('About $kAppName'),
        content: const Text(
          '$kTagline\n\nVersion 1.0.0\n\n'
          'Stay safe: meet in a public place, inspect the phone in person, check the IMEI, '
          'and pay only after you are happy with it.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await auth.signOut();
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(auth.error ?? 'Could not log out.')));
  }

  Future<void> _verifyEmail() async {
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    // It may have been verified in a browser already.
    if (!await auth.checkVerified()) {
      messenger.showSnackBar(SnackBar(content: Text(auth.error ?? 'Something went wrong.')));
      return;
    }
    if (auth.user?.emailVerified ?? true) return;
    final ok = await auth.resendVerification();
    messenger.showSnackBar(SnackBar(
      content: Text((ok ? auth.info : auth.error) ?? 'Something went wrong.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final lp = context.watch<ListingProvider>();
    final op = context.watch<OrderProvider>();

    if (user == null) {
      return const Scaffold(body: EmptyState(icon: Icons.person_off_outlined, message: 'You are not logged in.'));
    }

    final listed = lp.myListings.length;
    final sold = lp.myListings.where((l) => l.status == ListingStatus.sold).length;
    final bought = op.buying.where((o) => o.status == OrderStatus.completed).length;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header: dark green with light text
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 24),
            color: AppColors.forest,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.emerald,
                  child: Text(
                    user.fullName.trim().isEmpty ? '?' : user.fullName.trim()[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                Text(user.fullName, style: AppTheme.heading(size: 22, color: AppColors.cream)),
                const SizedBox(height: 2),
                Text(user.city, style: const TextStyle(color: AppColors.cream)),
                const SizedBox(height: 10),
                if (user.emailVerified)
                  const StatusChip(label: 'Email verified', background: AppColors.emerald, foreground: Colors.white)
                else
                  TextButton(
                    onPressed: _verifyEmail,
                    child: const Text(
                      'Verify email',
                      style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Quick numbers
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: _card(),
                  child: Row(
                    children: [
                      _Stat(label: 'Listed', value: listed),
                      _Stat(label: 'Sold', value: sold),
                      if (kOrdersEnabled) _Stat(label: 'Bought', value: bought),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // My details
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: _card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('My details', style: AppTheme.heading(size: 18)),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.emerald),
                            label: const Text('Edit', style: TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      _Line('Name', user.fullName),
                      _Line('Email', user.email),
                      _Line('Phone', user.phone),
                      _Line('City', user.city),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (kOrdersEnabled)
                  _MenuTile(
                    icon: Icons.receipt_long_outlined,
                    title: 'My Orders',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersScreen())),
                  ),
                _MenuTile(
                  icon: Icons.lock_outline,
                  title: 'Change password',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
                ),
                _MenuTile(icon: Icons.info_outline, title: 'About $kAppName', onTap: _about),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Log out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _card() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      );
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text('$value', style: AppTheme.heading(size: 24)),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final String label;
  final String value;
  const _Line(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 70, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _MenuTile({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      // A Material, not a coloured box: that would hide the tap effect.
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.line),
        ),
        child: ListTile(
          leading: Icon(icon, color: AppColors.forest),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
          onTap: onTap,
        ),
      ),
    );
  }
}
