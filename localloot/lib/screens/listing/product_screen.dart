<<<<<<< Updated upstream

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/heart_button.dart';
import '../../models/listing.dart';
import '../../providers/auth_provider.dart';
import '../../services/service_registry.dart';
import '../orders/buy_request_sheet.dart';
import '../report/report_screen.dart';

/// Product details screen shown after tapping a listing.
class ProductScreen extends StatelessWidget {
  final Listing listing;

  const ProductScreen({super.key, required this.listing});
=======
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens
import 'package:url_launcher/url_launcher.dart'; // Imports the tool that opens the dialler, WhatsApp and links

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/empty_state.dart'; // Imports the empty state
import '../../core/widgets/heart_button.dart'; // Imports the heart button
import '../../models/listing.dart'; // Imports the listing data model
import '../../providers/auth_provider.dart'; // Imports the auth provider
import '../../services/service_registry.dart'; // Imports the service registry
import '../orders/buy_request_sheet.dart'; // Imports the buy request sheet
import '../report/report_screen.dart'; // Imports the report screen

/// What a buyer sees after tapping a phone card.
class ProductScreen extends StatelessWidget { // The product screen widget; it holds no changing state
  final Listing listing; // Holds the listing
  const ProductScreen({super.key, required this.listing}); // Constructor with the values this widget needs
>>>>>>> Stashed changes

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final me = context.watch<AuthProvider>().user; // The signed-in user
    final isOwn = me != null && me.id == listing.sellerId; // Whether the user is the seller
    final sold = listing.status == ListingStatus.sold; // Whether the phone is sold
    final isNew = DateTime.now().difference(listing.createdAt).inDays < 3; // Posted in the last 3 days

<<<<<<< Updated upstream
    return Scaffold(
      backgroundColor: AppColors.splash,
      appBar: AppBar(
        backgroundColor: AppColors.splash,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Product details',
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: HeartButton(listingId: listing.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          _Gallery(photos: listing.photoUrls),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        formatRs(listing.askingPrice),
                        style: AppTheme.heading(size: 29).copyWith(
                          color: AppColors.forest,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (sold)
                      const StatusChip(
                        label: 'Sold',
                        background: Color(0x225B6B63),
                        foreground: AppColors.muted,
                      )
                    else if (isNew)
                      const StatusChip(
                        label: 'NEW',
                        background: AppColors.orange,
                        foreground: AppColors.forest,
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  listing.title,
                  style: const TextStyle(
                    fontSize: 21,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusChip(
                      label: listing.ptaStatus,
                      background: AppColors.forestSoft,
                      foreground: AppColors.forest,
                    ),
                    StatusChip(
                      label: listing.condition,
                      background: AppColors.emeraldSoft,
                      foreground: AppColors.forest,
                    ),
                    StatusChip(
                      label: listing.ageRange,
                      background: AppColors.orangeSoft,
                      foreground: AppColors.forest,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _DefectsBox(defects: listing.knownDefects),
                const SizedBox(height: 22),
                const _SectionHeading(
                  title: 'Description',
                  subtitle: 'About this phone',
                  icon: Icons.description_outlined,
                ),
                const SizedBox(height: 10),
                _InfoCard(
                  child: Text(
                    listing.description.trim().isEmpty
                        ? 'No description provided by the seller.'
                        : listing.description,
                    style: const TextStyle(
                      color: AppColors.ink,
                      height: 1.6,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const _SectionHeading(
                  title: 'Phone specifications',
                  subtitle: 'Important product information',
                  icon: Icons.phone_android,
                ),
                const SizedBox(height: 10),
                _DetailsCard(listing: listing),
                const SizedBox(height: 22),
                const _SectionHeading(
                  title: 'Seller information',
                  subtitle: 'Get in touch with the seller',
                  icon: Icons.person_outline,
                ),
                const SizedBox(height: 10),
                _SellerCard(
                  listing: listing,
                  showContact: !isOwn && !sold,
                ),
                const SizedBox(height: 22),
                const _SafetyCard(),
=======
    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar( // The bar at the top of the screen
        title: const Text('Phone details'), // Shows the text "Phone details"
        actions: [HeartButton(listingId: listing.id)], // The buttons of the dialog or bar
      ),
      body: ListView( // A scrolling list
        children: [ // The items inside, in order
          _Gallery(photos: listing.photoUrls), // The photos, which can be swiped
          Padding( // Adds empty space around its child
            padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
            child: Column( // Places the items below one another
              crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
              children: [ // The items inside, in order
                Text(formatRs(listing.askingPrice), style: AppTheme.heading(size: 28)), // Shows a piece of text
                const SizedBox(height: 4), // Empty space, 4 high
                Text(listing.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)), // Shows a piece of text
                const SizedBox(height: 10), // Empty space, 10 high
                Wrap( // Places items in a row and wraps to the next line
                  spacing: 8, // Space between items in a row: 8
                  runSpacing: 6, // Space between rows: 6
                  children: [ // The items inside, in order
                    if (sold) const StatusChip(label: 'Sold', background: AppColors.mutedSoft, foreground: AppColors.textMuted), // Label for a sold phone
                    if (isNew && !sold) const StatusChip(label: 'Newest', background: AppColors.accent, foreground: AppColors.onAccent), // Label for a new phone
                    StatusChip(label: listing.ptaStatus), // A small coloured label
                    StatusChip(label: listing.condition), // A small coloured label
                    StatusChip(label: listing.ageRange), // A small coloured label
                  ],
                ),
                const SizedBox(height: 16), // Empty space, 16 high
                _DefectsBox(defects: listing.knownDefects), // The box with known defects
                const SizedBox(height: 16), // Empty space, 16 high
                const Text('Description', style: TextStyle(fontWeight: FontWeight.w700)), // Shows the text "Description"
                const SizedBox(height: 6), // Empty space, 6 high
                Text(listing.description, style: const TextStyle(height: 1.45)), // Shows a piece of text
                const SizedBox(height: 16), // Empty space, 16 high
                _DetailsCard(listing: listing), // The table with all details
                const SizedBox(height: 16), // Empty space, 16 high
                _SellerCard( // The box about the seller
                  listing: listing, // Passes on the listing
                  showContact: !isOwn && !sold, // Contact buttons only for other people's active phones
                ),
                const SizedBox(height: 16), // Empty space, 16 high
                const _SafetyCard(), // The box with safety advice
                const SizedBox(height: 12), // Empty space, 12 high
>>>>>>> Stashed changes
              ],
            ),
          ),
        ],
      ),
<<<<<<< Updated upstream
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: AppColors.line.withValues(alpha: 0.8),
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.forest.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sold)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'This phone has been sold.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      if (kOrdersEnabled && !isOwn) ...[
                        Expanded(
                          child: AppButton(
                            label: 'Buy request',
                            outlined: true,
                            onPressed: () =>
                                showBuyRequestSheet(context, listing),
=======
      bottomNavigationBar: Container( // A box that can have colour, size and padding
        decoration: const BoxDecoration( // Colour, border and corners of a box
          color: AppColors.card, // Colour: dark green
          border: Border(top: BorderSide(color: AppColors.line)), // The line around it
        ),
        child: SafeArea( // Keeps content away from the notch and system bars
          top: false, // No extra space at the top
          child: Padding( // Adds empty space around its child
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), // Space inside, around the content
            child: Column( // Places the items below one another
              mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
              children: [ // The items inside, in order
                if (sold) // When the phone is sold
                  const Text('This phone has been sold.', style: TextStyle(color: AppColors.textMuted)) // Shows the text "This phone has been sold."
                else // Otherwise
                  Row( // Places the items side by side
                    children: [ // The items inside, in order
                      if (kOrdersEnabled && !isOwn) ...[ // Only when the orders feature is switched on
                        Expanded( // Takes the space that is left
                          child: AppButton( // The app's standard button
                            label: 'Buy request', // The label: 'Buy request'
                            outlined: true, // Uses the bordered style: yes
                            onPressed: () => showBuyRequestSheet(context, listing), // What happens when the button is pressed
>>>>>>> Stashed changes
                          ),
                        ),
                        const SizedBox(width: 12), // Empty space, 12 wide
                      ],
<<<<<<< Updated upstream
                      Expanded(
                        flex: 2,
                        child: AppButton(
                          label: 'AI Deal Report',
                          accent: true,
                          icon: Icons.analytics_outlined,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ReportScreen(listing: listing),
                            ),
=======
                      Expanded( // Takes the space that is left
                        flex: 2, // Takes twice as much space as the others
                        child: AppButton( // The app's standard button
                          label: 'AI Deal Report', // The label: 'AI Deal Report'
                          accent: true, // Uses the orange style: yes
                          icon: Icons.analytics_outlined, // The icon: analytics icon
                          onPressed: () => Navigator.push( // What happens when the button is pressed
                            context, // Passes the current screen context
                            MaterialPageRoute(builder: (_) => ReportScreen(listing: listing)), // Opens a new full screen
>>>>>>> Stashed changes
                          ),
                        ),
                      ),
                    ],
                  ),
<<<<<<< Updated upstream
                const SizedBox(height: 8),
                const Text(
                  'AI estimates only. Always inspect the phone in person.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                  ),
=======
                const SizedBox(height: 6), // Empty space, 6 high
                const Text( // Shows a piece of text
                  'AI estimates only. Always inspect the phone in person.', // The text to show
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11.5), // Size, weight and colour of the text
>>>>>>> Stashed changes
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

<<<<<<< Updated upstream
class _Gallery extends StatefulWidget {
  final List<String> photos;

  const _Gallery({required this.photos});
=======
class _Gallery extends StatefulWidget { // The gallery widget; it can change while open
  final List<String> photos; // Holds the photos (list of texts)
  const _Gallery({required this.photos}); // Constructor with the values it needs
>>>>>>> Stashed changes

  @override // Replaces the version from the parent class
  State<_Gallery> createState() => _GalleryState(); // Creates the state object for this widget
}

class _GalleryState extends State<_Gallery> { // The changing state of the gallery
  int _page = 0; // The photo on the screen now

<<<<<<< Updated upstream
  @override
  Widget build(BuildContext context) {
    if (widget.photos.isEmpty) {
      return Container(
        height: 280,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.forestSoft,
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Center(
          child: Icon(
            Icons.phone_android,
            size: 80,
            color: AppColors.forest,
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 300,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.forestSoft,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          PageView.builder(
            itemCount: widget.photos.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _FullScreenGallery(
                      photos: widget.photos,
                      start: i,
                    ),
                  ),
=======
  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    if (widget.photos.isEmpty) { // When there are no photos
      return Container( // Returns the widget: a box that can have colour, size and padding
        height: 260, // Height: 260
        color: AppColors.raised, // Colour: lighter dark green
        child: const Center(child: Icon(Icons.phone_android, size: 72, color: AppColors.primary)), // Centres its child
      );
    }
    return SizedBox( // Returns the widget: a box with a fixed size
      height: 300, // Height: 300
      child: Stack( // Places the items on top of one another
        children: [ // The items inside, in order
          PageView.builder( // Pages that can be swiped sideways
            itemCount: widget.photos.length, // How many items there are
            onPageChanged: (i) => setState(() => _page = i), // What happens after a swipe
            itemBuilder: (_, i) => GestureDetector( // Builds one item
              onTap: () => Navigator.push( // What happens on a tap
                context, // Passes the current screen context
                MaterialPageRoute(builder: (_) => _FullScreenGallery(photos: widget.photos, start: i)), // Opens a new full screen
              ),
              child: Image.network( // Shows an image
                widget.photos[i], // The photo at this position
                fit: BoxFit.cover, // How the image fills its space: cover
                width: double.infinity, // Width: all the space there is
                errorBuilder: (_, _, _) => Container( // Shown when the image cannot load
                  color: AppColors.raised, // Colour: lighter dark green
                  child: const Icon(Icons.broken_image_outlined, size: 48, color: AppColors.primary), // Shows the broken image icon
>>>>>>> Stashed changes
                ),
                child: Image.network(
                  widget.photos[i],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              );
            },
          ),
<<<<<<< Updated upstream
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                '${_page + 1} / ${widget.photos.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
=======
          Positioned( // Puts the child at an exact place in the stack
            right: 12, // Distance from the right: 12
            bottom: 12, // Distance from the bottom: 12
            child: Container( // A box that can have colour, size and padding
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), // Space inside, around the content
              decoration: BoxDecoration(color: AppColors.raised, borderRadius: BorderRadius.circular(20)), // Colour, border and corners of a box
              child: Text( // Shows a piece of text
                '${_page + 1}/${widget.photos.length}', // The text to show
                style: const TextStyle(color: AppColors.text, fontSize: 12, fontWeight: FontWeight.w600), // Size, weight and colour of the text
>>>>>>> Stashed changes
              ),
            ),
          ),
          if (widget.photos.length > 1)
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.swipe,
                      color: Colors.white,
                      size: 14,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Swipe photos',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

<<<<<<< Updated upstream
class _FullScreenGallery extends StatelessWidget {
  final List<String> photos;
  final int start;

  const _FullScreenGallery({
    required this.photos,
    required this.start,
  });
=======
class _FullScreenGallery extends StatelessWidget { // The full screen gallery widget; it holds no changing state
  final List<String> photos; // Holds the photos (list of texts)
  final int start; // Holds the start (whole number)
  const _FullScreenGallery({required this.photos, required this.start}); // Constructor with the values it needs
>>>>>>> Stashed changes

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Scaffold( // Returns the widget: the basic page layout
      backgroundColor: Colors.black, // Background colour: black
      appBar: AppBar( // The bar at the top of the screen
        backgroundColor: Colors.black, // Background colour: black
        foregroundColor: Colors.white, // Text and icon colour: white
        iconTheme: const IconThemeData(color: Colors.white), // White icons on the black page
      ),
<<<<<<< Updated upstream
      body: PageView.builder(
        controller: PageController(initialPage: start),
        itemCount: photos.length,
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(
            child: Image.network(
              photos[i],
              fit: BoxFit.contain,
            ),
          ),
=======
      body: PageView.builder( // Pages that can be swiped sideways
        controller: PageController(initialPage: start), // Holds and reads the typed text
        itemCount: photos.length, // How many items there are
        itemBuilder: (_, i) => InteractiveViewer( // Builds one item
          minScale: 1, // Cannot be made smaller
          maxScale: 4, // Can be zoomed in up to 4 times
          child: Center(child: Image.network(photos[i], fit: BoxFit.contain)), // Centres its child
>>>>>>> Stashed changes
        ),
      ),
    );
  }
}

<<<<<<< Updated upstream
class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: AppColors.emeraldSoft,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.forest, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Widget child;

  const _InfoCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

class _DefectsBox extends StatelessWidget {
  final String defects;

  const _DefectsBox({required this.defects});

  @override
  Widget build(BuildContext context) {
    final none =
        defects.trim().isEmpty || defects.trim().toLowerCase() == 'none';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: none ? AppColors.emeraldSoft : AppColors.orangeSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: none
              ? AppColors.emerald.withValues(alpha: 0.25)
              : AppColors.orange.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              none
                  ? Icons.verified_outlined
                  : Icons.warning_amber_rounded,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  none ? 'No known defects' : 'Known defects',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  none
                      ? 'The seller says there are no known defects.'
                      : defects,
                  style: const TextStyle(
                    height: 1.4,
                    fontSize: 13,
                    color: AppColors.ink,
                  ),
                ),
=======
class _DefectsBox extends StatelessWidget { // The defects box widget; it holds no changing state
  final String defects; // Holds the defects (text)
  const _DefectsBox({required this.defects}); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final none = defects.trim().isEmpty || defects == 'None'; // Whether the seller says there are no defects
    return Container( // Returns the widget: a box that can have colour, size and padding
      width: double.infinity, // Width: all the space there is
      padding: const EdgeInsets.all(14), // Space inside, around the content: 14 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: none ? AppColors.primarySoft : AppColors.accentSoft, // Colour
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
      ),
      child: Row( // Places the items side by side
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          Icon(none ? Icons.check_circle_outline : Icons.warning_amber_rounded, color: AppColors.primary), // Shows an icon
          const SizedBox(width: 10), // Empty space, 10 wide
          Expanded( // Takes the space that is left
            child: Column( // Places the items below one another
              crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
              children: [ // The items inside, in order
                const Text('Known defects', style: TextStyle(fontWeight: FontWeight.w700)), // Shows the text "Known defects"
                const SizedBox(height: 2), // Empty space, 2 high
                Text(none ? 'The seller says there are no known defects.' : defects), // Shows a piece of text
>>>>>>> Stashed changes
              ],
            ),
          ),
        ],
      ),
    );
  }
}

<<<<<<< Updated upstream
class _DetailsCard extends StatelessWidget {
  final Listing listing;

  const _DetailsCard({required this.listing});

  @override
  Widget build(BuildContext context) {
    final l = listing;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          _DetailRow('Brand', l.brand),
          _DetailRow('Model', l.model),
          _DetailRow('Storage', l.storage),
          _DetailRow('PTA status', l.ptaStatus),
          _DetailRow('Age', l.ageRange),
          _DetailRow('Condition', l.condition),
          _DetailRow('Payment accepted', l.paymentPreferences.join(', ')),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: AppColors.line),
          ),
          _DetailRow('RAM', l.ram),
          _DetailRow(
            'Original price',
            l.originalPrice == null ? null : formatRs(l.originalPrice!),
          ),
          _DetailRow(
            'Battery health',
            l.batteryHealth == null ? null : '${l.batteryHealth}%',
          ),
          _DetailRow(
            'In the box',
            l.accessories.isEmpty ? null : l.accessories.join(', '),
          ),
          _DetailRow('Warranty', l.warranty),
          _DetailRow('Repair history', l.repairHistory),
          _DetailRow('Reason for selling', l.reasonForSelling),
=======
class _DetailsCard extends StatelessWidget { // The details card widget; it holds no changing state
  final Listing listing; // Holds the listing
  const _DetailsCard({required this.listing}); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final l = listing; // Short name for the listing
    return Container( // Returns the widget: a box that can have colour, size and padding
      padding: const EdgeInsets.all(14), // Space inside, around the content: 14 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.card, // Colour: dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all(color: AppColors.line), // The line around it
      ),
      child: Column( // Places the items below one another
        children: [ // The items inside, in order
          _DetailRow('Brand', l.brand), // Shows the row "Brand"
          _DetailRow('Model', l.model), // Shows the row "Model"
          _DetailRow('Storage', l.storage), // Shows the row "Storage"
          _DetailRow('PTA status', l.ptaStatus), // Shows the row "PTA status"
          _DetailRow('Age', l.ageRange), // Shows the row "Age"
          _DetailRow('Condition', l.condition), // Shows the row "Condition"
          _DetailRow('Payment accepted', l.paymentPreferences.join(', ')), // Shows the row "Payment accepted"
          const Divider(height: 24), // A thin line between items
          _DetailRow('RAM', l.ram), // Shows the row "RAM"
          _DetailRow('Original price', l.originalPrice == null ? null : formatRs(l.originalPrice!)), // Shows the row "Original price"
          _DetailRow('Battery health', l.batteryHealth == null ? null : '${l.batteryHealth}%'), // Shows the row "Battery health"
          _DetailRow('In the box', l.accessories.isEmpty ? null : l.accessories.join(', ')), // Shows the row "In the box"
          _DetailRow('Warranty', l.warranty), // Shows the row "Warranty"
          _DetailRow('Repair history', l.repairHistory), // Shows the row "Repair history"
          _DetailRow('Reason for selling', l.reasonForSelling), // Shows the row "Reason for selling"
>>>>>>> Stashed changes
        ],
      ),
    );
  }
}

<<<<<<< Updated upstream
class _DetailRow extends StatelessWidget {
  final String label;
  final String? value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final missing = value == null || value!.trim().isEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              missing ? 'Not provided' : value!,
              style: TextStyle(
                color: missing ? AppColors.muted : AppColors.ink,
                fontSize: 13,
                fontStyle: missing ? FontStyle.italic : FontStyle.normal,
                fontWeight: missing ? FontWeight.w400 : FontWeight.w600,
=======
class _DetailRow extends StatelessWidget { // The detail row widget; it holds no changing state
  final String label; // Holds the label (text)
  final String? value; // Holds the value (text, may be empty)
  const _DetailRow(this.label, this.value); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final missing = value == null || value!.trim().isEmpty; // Whether the seller left this empty
    return Padding( // Returns the widget: adds empty space around its child
      padding: const EdgeInsets.symmetric(vertical: 5), // Space inside, around the content
      child: Row( // Places the items side by side
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          SizedBox(width: 130, child: Text(label, style: const TextStyle(color: AppColors.textMuted))), // A box with a fixed size
          Expanded( // Takes the space that is left
            child: Text( // Shows a piece of text
              missing ? 'Not provided' : value!, // Says so, or shows the value
              style: TextStyle( // Size, weight and colour of the text
                color: missing ? AppColors.textMuted : AppColors.text, // Colour
                fontStyle: missing ? FontStyle.italic : FontStyle.normal, // Slanted text when it is missing
                fontWeight: missing ? FontWeight.w400 : FontWeight.w500, // How bold the text is
>>>>>>> Stashed changes
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerCard extends StatefulWidget { // The seller card widget; it can change while open
  final Listing listing; // Holds the listing
  final bool showContact; // Whether the contact buttons are shown

  const _SellerCard({ // Constructor; its values are listed below
    required this.listing, // The listing (required)
    required this.showContact, // The show contact (required)
  });

  @override // Replaces the version from the parent class
  State<_SellerCard> createState() => _SellerCardState(); // Creates the state object for this widget
}

<<<<<<< Updated upstream
class _SellerCardState extends State<_SellerCard> {
  // The seller's number is fetched only when the buyer taps a contact button.
  String? _phone;
  bool _loading = false;

  Future<void> _contact(Uri Function(String phone) uri) async {
    final messenger = ScaffoldMessenger.of(context);

    void show(String text) {
      messenger.showSnackBar(SnackBar(content: Text(text)));
    }

    setState(() => _loading = true);

    try {
      final phone = _phone ??=
          await ServiceRegistry.contacts.sellerPhone(widget.listing.id);

      if (!mounted) return;

      final opened = await launchUrl(
        uri(phone),
        mode: LaunchMode.externalApplication,
      ).catchError((Object _) => false);

      if (!opened) {
        show('Could not open that app on this phone.');
      }
    } catch (e) {
      if (mounted) {
        show(errorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _call() {
    _contact((phone) => Uri(scheme: 'tel', path: phone));
  }

  void _whatsapp() {
    _contact((phone) {
      final international = phone.startsWith('0')
          ? '92${phone.substring(1)}'
          : phone.replaceFirst('+', '');

      final text =
          'Hi, is your ${widget.listing.title} still available on LocalLoot?';

      return Uri.https('wa.me', '/$international', {'text': text});
    });
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final name = listing.sellerName.trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: AppColors.forest,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Center(
                  child: Text(
                    name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'LocalLoot seller' : name,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.muted,
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            listing.sellerCity,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
=======
class _SellerCardState extends State<_SellerCard> { // The changing state of the seller card
  // The seller's number is never shown on screen. It is only fetched when the
  // buyer taps a button, and goes straight to the dialer or WhatsApp.
  String? _phone; // Holds the phone number (text, may be empty)
  bool _loading = false; // Remembers "loading"; starts as no

  Future<void> _contact(Uri Function(String phone) uri) async { // Gets the seller's number and opens an app with it
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
    void show(String text) => messenger.showSnackBar(SnackBar(content: Text(text))); // Helper that shows a message at the bottom

    setState(() => _loading = true); // Updates "loading" and redraws
    try { // Try this; errors are handled below
      final phone = _phone ??= await ServiceRegistry.contacts.sellerPhone(widget.listing.id); // Asks the server for the number, only the first time
      if (!mounted) return; // the buyer left while it was loading
      final opened = await launchUrl(uri(phone), mode: LaunchMode.externalApplication) // Opens the dialler or WhatsApp
          .catchError((Object _) => false); // Counts an error as "not opened"
      if (!opened) show('Could not open that app on this phone.'); // Says so when no app could open it
    } catch (e) { // If anything goes wrong
      if (mounted) show(errorMessage(e)); // Shows why the number could not be loaded
    } finally { // Always runs, after success or failure
      if (mounted) setState(() => _loading = false); // Updates "loading" and redraws, if still open
    }
  }

  void _call() => _contact((phone) => Uri(scheme: 'tel', path: phone)); // Opens the dialler with the number

  void _whatsapp() => _contact((phone) { // Opens a WhatsApp chat with the number
        final international = // WhatsApp needs the country code
            phone.startsWith('0') ? '92${phone.substring(1)}' : phone.replaceFirst('+', ''); // Changes 03... to 923...
        final text = 'Hi, is your ${widget.listing.title} still available on LocalLoot?'; // The first message, already written
        return Uri.https('wa.me', '/$international', {'text': text}); // The WhatsApp link with number and message
      });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final listing = widget.listing; // The phone on this page
    final name = listing.sellerName.trim(); // The seller's name
    return Container( // Returns the widget: a box that can have colour, size and padding
      padding: const EdgeInsets.all(14), // Space inside, around the content: 14 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.card, // Colour: dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all(color: AppColors.line), // The line around it
      ),
      child: Column( // Places the items below one another
        children: [ // The items inside, in order
          Row( // Places the items side by side
            children: [ // The items inside, in order
              CircleAvatar( // A round picture or letter
                radius: 22, // Size of the circle: 22
                backgroundColor: AppColors.primary, // Background colour: bright green
                child: Text( // Shows a piece of text
                  name.isEmpty ? '?' : name[0].toUpperCase(), // The first letter of the name, or a question mark
                  style: const TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w700, fontSize: 18), // Size, weight and colour of the text
                ),
              ),
              const SizedBox(width: 12), // Empty space, 12 wide
              Expanded( // Takes the space that is left
                child: Column( // Places the items below one another
                  crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
                  children: [ // The items inside, in order
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w600)), // Shows a piece of text
                    Text(listing.sellerCity, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)), // Shows a piece of text
>>>>>>> Stashed changes
                  ],
                ),
              ),
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.emerald,
                size: 21,
              ),
            ],
          ),
<<<<<<< Updated upstream
          if (widget.showContact) ...[
            const SizedBox(height: 12),
            const Divider(color: AppColors.line),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Call',
                    outlined: true,
                    icon: Icons.call_outlined,
                    onPressed: _loading ? null : _call,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: 'WhatsApp',
                    outlined: true,
                    icon: Icons.chat_outlined,
                    onPressed: _loading ? null : _whatsapp,
                  ),
                ),
=======
          if (widget.showContact) ...[ // Only when contact is allowed
            const SizedBox(height: 12), // Empty space, 12 high
            Row( // Places the items side by side
              children: [ // The items inside, in order
                Expanded(child: AppButton(label: 'Call', outlined: true, icon: Icons.call_outlined, onPressed: _loading ? null : _call)), // Takes the space that is left
                const SizedBox(width: 12), // Empty space, 12 wide
                Expanded(child: AppButton(label: 'WhatsApp', outlined: true, icon: Icons.chat_outlined, onPressed: _loading ? null : _whatsapp)), // Takes the space that is left
>>>>>>> Stashed changes
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SafetyCard extends StatelessWidget { // The safety card widget; it holds no changing state
  const _SafetyCard(); // Constructor with the values it needs

<<<<<<< Updated upstream
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.forestSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.forest.withValues(alpha: 0.12),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: AppColors.forest,
            size: 25,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stay safe while buying',
                  style: TextStyle(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Meet in a public place, inspect the phone in person, check the IMEI, and pay only after you are happy with it. LocalLoot supports your decision but cannot guarantee a safe deal.',
                  style: TextStyle(
                    color: AppColors.ink,
                    height: 1.5,
                    fontSize: 12,
                  ),
                ),
              ],
=======
  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Container( // Returns the widget: a box that can have colour, size and padding
      padding: const EdgeInsets.all(14), // Space inside, around the content: 14 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.raised, // Colour: lighter dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
      ),
      child: const Row( // Places the items side by side
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          Icon(Icons.shield_outlined, color: AppColors.primary), // Shows the shield icon
          SizedBox(width: 10), // Empty space, 10 wide
          Expanded( // Takes the space that is left
            child: Text( // Shows a piece of text
              'Stay safe: meet in a public place, inspect the phone in person, check the IMEI, and pay only after you are happy with it. LocalLoot supports your decision but cannot guarantee a safe deal.', // The text to show
              style: TextStyle(height: 1.4, fontSize: 13), // Size, weight and colour of the text
>>>>>>> Stashed changes
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const StatusChip({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
