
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

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (kOrdersEnabled) {
        context.read<OrderProvider>().load();
      }
    });
  }

  Future<void> _openSellScreen() async {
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
      backgroundColor: AppColors.splash,

      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          MyListingsScreen(),
          SavedScreen(),
          ProfileScreen(),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'localLootSellButton',
        onPressed: _openSellScreen,
        backgroundColor: AppColors.orange,
        foregroundColor: AppColors.forest,
        elevation: 5,
        highlightElevation: 7,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        icon: const Icon(
          Icons.add_rounded,
          size: 23,
        ),
        label: const Text(
          'Sell Item',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            letterSpacing: 0.2,
          ),
        ),
      ),

      floatingActionButtonLocation:
          FloatingActionButtonLocation.endFloat,

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
             color: AppColors.forest.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          height: 76,
          selectedIndex: _index,
          onDestinationSelected: _onTabSelected,
          backgroundColor: Colors.white,
          indicatorColor: AppColors.emeraldSoft,
          elevation: 0,
          labelBehavior:
              NavigationDestinationLabelBehavior.alwaysShow,

          destinations: [
            NavigationDestination(
              icon: const Icon(
                Icons.home_outlined,
                size: 23,
              ),
              selectedIcon: const Icon(
                Icons.home_rounded,
                size: 25,
              ),
              label: 'Home',
            ),

            NavigationDestination(
              icon: Badge(
                isLabelVisible: pending > 0,
                label: Text('$pending'),
                child: const Icon(
                  Icons.grid_view_outlined,
                  size: 23,
                ),
              ),
              selectedIcon: Badge(
                isLabelVisible: pending > 0,
                label: Text('$pending'),
                child: const Icon(
                  Icons.grid_view_rounded,
                  size: 25,
                ),
              ),
              label: 'Listings',
            ),

            const NavigationDestination(
              icon: Icon(
                Icons.favorite_border_rounded,
                size: 23,
              ),
              selectedIcon: Icon(
                Icons.favorite_rounded,
                size: 25,
              ),
              label: 'Saved',
            ),

            const NavigationDestination(
              icon: Icon(
                Icons.person_outline_rounded,
                size: 23,
              ),
              selectedIcon: Icon(
                Icons.person_rounded,
                size: 25,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
