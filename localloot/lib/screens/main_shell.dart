import 'package:flutter/services.dart';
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

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;

  // Drives the soft glowing halo around the Sell button.
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (kOrdersEnabled) {
        context.read<OrderProvider>().load();
      }
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _openSellScreen() async {
    HapticFeedback.mediumImpact();

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SellFormScreen(),
      ),
    );

    if (!mounted) return;

    final listings = context.read<ListingProvider>();

    await Future.wait([
      listings.loadFeed(),
      listings.loadMyListings(),
    ]);
  }

  void _refreshSelectedTab(int index) {
    final listings = context.read<ListingProvider>();

    switch (index) {
      case 0:
        listings.loadFeed();
        break;
      case 1:
        listings.loadMyListings();
        break;
      case 2:
        listings.loadSaved();
        break;
      case 3:
        listings.loadMyListings();
        break;
    }
  }

  void _onTabSelected(int index) {
    HapticFeedback.selectionClick();

    if (_index == index) {
      _refreshSelectedTab(index);
      return;
    }

    setState(() {
      _index = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pending = context.watch<OrderProvider>().sellerPendingCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          MyListingsScreen(),
          SavedScreen(),
          ProfileScreen(),
        ],
      ),

      // The floating dock. The bar's own background is transparent, so the
      // pill looks like it hovers above the page instead of being attached.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: SizedBox(
            height: _FloatingDock.totalHeight,
            child: _FloatingDock(
              index: _index,
              pending: pending,
              pulse: _pulse,
              onTabSelected: _onTabSelected,
              onSell: _openSellScreen,
            ),
          ),
        ),
      ),
    );
  }
}

/// The pill shaped dock with four tabs and a raised Sell button in the middle.
class _FloatingDock extends StatelessWidget {
  static const double dockHeight = 68;
  static const double lift = 24; // How much room is kept above the dock
  static const double totalHeight = dockHeight + lift;
  static const double sellSize = 60;

  final int index;
  final int pending;
  final Animation<double> pulse;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onSell;

  const _FloatingDock({
    required this.index,
    required this.pending,
    required this.pulse,
    required this.onTabSelected,
    required this.onSell,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        // The dock body
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: dockHeight,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.raised,
                  AppColors.card,
                ],
              ),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.22),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow.withValues(alpha: AppColors.isDark ? 0.45 : 0.16),
                  blurRadius: 28,
                  spreadRadius: -4,
                  offset: const Offset(0, 14),
                ),
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  blurRadius: 24,
                  spreadRadius: -6,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    label: 'Home',
                    selected: index == 0,
                    onTap: () => onTabSelected(0),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.grid_view_outlined,
                    selectedIcon: Icons.grid_view_rounded,
                    label: 'Listings',
                    selected: index == 1,
                    badge: pending,
                    onTap: () => onTabSelected(1),
                  ),
                ),

                // Empty space under the raised Sell button, with its label.
                SizedBox(
                  width: 78,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Text(
                        'Sell',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: AppColors.accent.withValues(alpha: 0.95),
                        ),
                      ),
                    ),
                  ),
                ),

                Expanded(
                  child: _NavItem(
                    icon: Icons.favorite_border_rounded,
                    selectedIcon: Icons.favorite_rounded,
                    label: 'Saved',
                    selected: index == 2,
                    onTap: () => onTabSelected(2),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.person_outline_rounded,
                    selectedIcon: Icons.person_rounded,
                    label: 'Profile',
                    selected: index == 3,
                    onTap: () => onTabSelected(3),
                  ),
                ),
              ],
            ),
          ),
        ),

        // The raised Sell button with a pulsing halo
        Positioned(
          top: 8,
          child: _SellButton(
            size: sellSize,
            pulse: pulse,
            onTap: onSell,
          ),
        ),
      ],
    );
  }
}

/// One tab. The selected one gets a glowing pill behind its icon.
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? AppColors.primary : AppColors.textMuted;

    Widget iconWidget = AnimatedScale(
      scale: selected ? 1.08 : 1.0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      child: Icon(
        selected ? selectedIcon : icon,
        size: 23,
        color: color,
      ),
    );

    if (badge > 0) {
      iconWidget = Badge(
        label: Text('$badge'),
        backgroundColor: AppColors.accent,
        textColor: AppColors.onAccent,
        child: iconWidget,
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: selected ? 54 : 38,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.18)
                      : Colors.transparent,
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.30),
                            blurRadius: 14,
                            spreadRadius: -2,
                          ),
                        ]
                      : const [],
                ),
                child: iconWidget,
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: 0.2,
                  color: color,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The big orange Sell button that floats above the dock.
class _SellButton extends StatefulWidget {
  final double size;
  final Animation<double> pulse;
  final VoidCallback onTap;

  const _SellButton({
    required this.size,
    required this.pulse,
    required this.onTap,
  });

  @override
  State<_SellButton> createState() => _SellButtonState();
}

class _SellButtonState extends State<_SellButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final size = widget.size;

    return Semantics(
      button: true,
      label: 'Sell item',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Pulsing halo
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: widget.pulse,
                  builder: (context, _) {
                    final t = Curves.easeOut.transform(widget.pulse.value);
                    final haloSize = size + 18 * t;

                    return Container(
                      width: haloSize,
                      height: haloSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent
                            .withValues(alpha: 0.30 * (1 - t)),
                      ),
                    );
                  },
                ),
              ),

              // The button itself
              AnimatedScale(
                scale: _pressed ? 0.90 : 1.0,
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _shade(AppColors.accent, 0.10),
                        AppColors.accent,
                        _shade(AppColors.accent, -0.08),
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.background,
                      width: 4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.55),
                        blurRadius: 20,
                        spreadRadius: 0,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 32,
                    color: AppColors.onAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Makes a lighter (+) or darker (-) version of a colour, so the Sell button
/// gradient follows whatever accent colour the theme uses.
Color _shade(Color color, double amount) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
      .toColor();
}