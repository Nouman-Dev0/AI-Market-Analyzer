import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/app_colors.dart';
import '../../../core/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/listing_provider.dart';

/// Dark green top area of Home: welcome line, city and the search bar.
/// Search updates the feed about half a second after the user stops typing.
class HomeHeader extends StatefulWidget {
  const HomeHeader({super.key});

  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _search(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      final lp = context.read<ListingProvider>();
      lp.loadFeed(newFilter: lp.filter.copy()..query = text.trim());
    });
    setState(() {});
  }

  void _clear() {
    _controller.clear();
    _search('');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final query = context.select<ListingProvider, String>((p) => p.filter.query);

    // Filters were reset somewhere else (sheet, empty state): clear the box too.
    if (query.isEmpty && _controller.text.isNotEmpty && !_focus.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.clear();
      });
    }

    final city = user?.city ?? '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome to $kAppName, ${user?.firstName ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.heading(size: 19, color: AppColors.cream),
                  ),
                  const SizedBox(height: 2),
                  // Must stay on one line: HomeScreen sets the header height
                  // for exactly two lines of text. Shrinks instead of wrapping.
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(kTagline, maxLines: 1, style: TextStyle(color: AppColors.cream, fontSize: 12.5)),
                  ),
                ],
              ),
            ),
            if (city.isNotEmpty)
              Container(
                // Leaves room for the welcome text when the font is large.
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppColors.emerald, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on, size: 14, color: Colors.white),
                    const SizedBox(width: 3),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          city,
                          maxLines: 1,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            onChanged: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search phones, e.g. iPhone 11',
              hintStyle: const TextStyle(color: AppColors.muted),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              prefixIcon: const Icon(Icons.search, color: AppColors.forest),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Icons.close, color: AppColors.muted), onPressed: _clear),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
