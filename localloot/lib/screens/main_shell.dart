import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/constants.dart';
import '../providers/listing_provider.dart';
import '../providers/order_provider.dart';
import 'home/home_screen.dart';
import 'listing/my_listings_screen.dart';
import 'listing/sell_form_screen.dart';
import 'profile/profile_screen.dart';
import 'saved/saved_screen.dart';

/// The app after login: four tabs and the round Sell button in the middle.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _barPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);

  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Load orders once so the badge on My Listings is right from the start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (kOrdersEnabled && mounted) context.read<OrderProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pending = context.watch<OrderProvider>().sellerPendingCount;
    // Tab labels stop growing at 1.3x, like Flutter's own NavigationBar, and
    // the bar gets taller to fit them.
    final labelScaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          SavedScreen(),
          MyListingsScreen(),
          ProfileScreen(),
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
        padding: _barPadding,
        height: math.max(80, _barPadding.vertical + _NavItem.heightFor(labelScaler)),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: labelScaler),
          child: Row(
            children: [
              _NavItem(icon: Icons.home_rounded, label: 'Home', selected: _index == 0, onTap: () => setState(() => _index = 0)),
              _NavItem(
                icon: Icons.favorite_rounded,
                label: 'Saved',
                selected: _index == 1,
                onTap: () {
                  setState(() => _index = 1);
                  context.read<ListingProvider>().loadSaved();
                },
              ),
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
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  static const _padding = 6.0;
  static const _iconSize = 24.0;
  static const _gap = 2.0;
  static const _fontSize = 11.0;
  static const _lineHeight = 1.4;

  /// Height of one tab, rounded up so text rounding cannot overflow it.
  static double heightFor(TextScaler scaler) =>
      _padding * 2 + _iconSize + _gap + (scaler.scale(_fontSize) * _lineHeight).ceilToDouble();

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
          padding: const EdgeInsets.symmetric(vertical: _padding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                child: Icon(icon, color: color, size: _iconSize),
              ),
              const SizedBox(height: _gap),
              // Shrinks a long label to the tab width instead of cutting it off.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(color: color, fontSize: _fontSize, height: _lineHeight),
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}