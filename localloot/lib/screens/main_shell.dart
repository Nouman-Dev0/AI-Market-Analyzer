import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../providers/order_provider.dart';
import 'listing/my_listings_screen.dart';
import 'listing/sell_form_screen.dart';

/// The app after login: four tabs and the round Sell button in the middle.
///
/// PARTNER: replace the three _PartnerSlot widgets below with your screens,
/// one line each: Home, Saved and Profile.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Load orders once so the badge on My Listings is right from the start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrderProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pending = context.watch<OrderProvider>().sellerPendingCount;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          _PartnerSlot(label: 'Home'), // PARTNER: HomeScreen()
          _PartnerSlot(label: 'Saved'), // PARTNER: SavedScreen()
          MyListingsScreen(),
          _PartnerSlot(label: 'Profile'), // PARTNER: ProfileScreen()
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Sell a phone',
        backgroundColor: AppColors.orange,
        foregroundColor: AppColors.forest,
        shape: const CircleBorder(),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SellFormScreen()),
        ),
        child: const Icon(Icons.add_rounded, size: 34),
      ),
      bottomNavigationBar: BottomAppBar(
        color: AppColors.forest,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          children: [
            _NavItem(icon: Icons.home_rounded, label: 'Home', selected: _index == 0, onTap: () => setState(() => _index = 0)),
            _NavItem(icon: Icons.favorite_rounded, label: 'Saved', selected: _index == 1, onTap: () => setState(() => _index = 1)),
            const SizedBox(width: 64),
            _NavItem(
              icon: Icons.sell_rounded,
              label: 'My Listings',
              selected: _index == 2,
              badge: pending,
              onTap: () => setState(() => _index = 2),
            ),
            _NavItem(icon: Icons.person_rounded, label: 'Profile', selected: _index == 3, onTap: () => setState(() => _index = 3)),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    // Light text on the dark green bar. Orange marks the selected tab.
    final color = selected ? AppColors.orange : AppColors.cream;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: color, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

/// Temporary tab body until the partner's screen replaces it.
class _PartnerSlot extends StatelessWidget {
  final String label;
  const _PartnerSlot({required this.label});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '$label screen is built in the partner commit.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
