
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../models/listing.dart'; // Imports the listing data model
import '../listing/product_screen.dart'; // Imports the product screen

/// 2 or 3 phones side by side. The lowest price is marked.
class CompareScreen extends StatelessWidget { // The compare screen widget; it holds no changing state
  final List<Listing> listings; // Holds the listings
  const CompareScreen({super.key, required this.listings}); // Constructor with the values this widget needs

  static const double _labelWidth = 110; // Width of the first column
  static const double _colWidth = 150; // Width of each phone's column

  TableRow _row(String label, List<String> values, {int? highlight}) { // Builds one row of the comparison
    return TableRow( // Returns the widget: one row of the table
      children: [ // The items inside, in order
        Padding( // Adds empty space around its child
          padding: const EdgeInsets.all(10), // Space inside, around the content: 10 on every side
          child: Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)), // Shows a piece of text
        ),
        for (var i = 0; i < values.length; i++) // Goes through the phones
          Padding( // Adds empty space around its child
            padding: const EdgeInsets.all(10), // Space inside, around the content: 10 on every side
            child: Text( // Shows a piece of text
              values[i], // The value of this phone
              style: TextStyle( // Size, weight and colour of the text
                fontWeight: highlight == i ? FontWeight.w700 : FontWeight.w400, // How bold the text is
                color: highlight == i ? AppColors.primary : AppColors.text, // Colour
              ),
            ),
          ),
      ],
    );
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    // index of the cheapest phone
    var cheapest = 0; // Starts with the first phone
    for (var i = 1; i < listings.length; i++) { // Compares it with the others
      if (listings[i].askingPrice < listings[cheapest].askingPrice) cheapest = i; // Remembers the cheaper one
    }

    String opt(String? v) => (v == null || v.trim().isEmpty) ? 'Not provided' : v; // Says so when the seller left it empty

    final header = TableRow( // The top row with photos and names
      children: [ // The items inside, in order
        const SizedBox.shrink(), // Shows nothing
        for (final l in listings) // Goes through the phones
          Padding( // Adds empty space around its child
            padding: const EdgeInsets.all(10), // Space inside, around the content: 10 on every side
            child: Column( // Places the items below one another
              crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
              children: [ // The items inside, in order
                ClipRRect( // Cuts the child to rounded corners
                  borderRadius: BorderRadius.circular(10), // Rounds the corners: radius 10
                  child: SizedBox( // A box with a fixed size
                    width: 100, // Width: 100
                    height: 100, // Height: 100
                    child: l.photoUrls.isEmpty // Shows an icon when there is no photo
                        ? Container(color: AppColors.raised, child: const Icon(Icons.phone_android, color: AppColors.primary)) // If so: a box that can have colour, size and padding
                        : Image.network( // If not: shows an image
                            l.photoUrls.first, // The first photo
                            fit: BoxFit.cover, // How the image fills its space: cover
                            errorBuilder: (_, _, _) => Container(color: AppColors.raised), // Shown when the image cannot load
                          ),
                  ),
                ),
                const SizedBox(height: 8), // Empty space, 8 high
                Text(l.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)), // Shows a piece of text
              ],
            ),
          ),
      ],
    );

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: const Text('Compare phones')), // The bar at the top of the screen
      body: SingleChildScrollView( // Makes the content scroll when it is too tall
        child: SingleChildScrollView( // Makes the content scroll when it is too tall
          scrollDirection: Axis.horizontal, // The direction of scrolling: horizontal
          child: Padding( // Adds empty space around its child
            padding: const EdgeInsets.all(12), // Space inside, around the content: 12 on every side
            child: Container( // A box that can have colour, size and padding
              decoration: BoxDecoration( // Colour, border and corners of a box
                color: AppColors.card, // Colour: dark green
                borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
                border: Border.all(color: AppColors.line), // The line around it
              ),
              clipBehavior: Clip.antiAlias, // Cuts off anything outside the corners
              child: Table( // A table with rows and columns
                columnWidths: { // The width of each column
                  0: const FixedColumnWidth(_labelWidth), // The first column holds the labels
                  for (var i = 0; i < listings.length; i++) i + 1: const FixedColumnWidth(_colWidth), // The other columns hold the phones
                },
                border: const TableBorder(horizontalInside: BorderSide(color: AppColors.line)), // The line around it
                defaultVerticalAlignment: TableCellVerticalAlignment.top, // Starts the text at the top of the cell
                children: [ // The items inside, in order
                  header, // Puts the photos and names on top
                  _row('Price', [for (final l in listings) formatRs(l.askingPrice)], highlight: cheapest), // Compares the prices and marks the cheapest
                  _row('Storage', [for (final l in listings) l.storage]), // Compares "Storage" of each phone
                  _row('RAM', [for (final l in listings) opt(l.ram)]), // Compares "RAM" of each phone
                  _row('PTA', [for (final l in listings) l.ptaStatus]), // Compares "PTA" of each phone
                  _row('Condition', [for (final l in listings) l.condition]), // Compares "Condition" of each phone
                  _row('Age', [for (final l in listings) l.ageRange]), // Compares "Age" of each phone
                  _row('Battery', [for (final l in listings) l.batteryHealth == null ? 'Not provided' : '${l.batteryHealth}%']), // Compares "Battery" of each phone
                  _row('Known defects', [for (final l in listings) l.knownDefects]), // Compares "Known defects" of each phone
                  _row('In the box', [for (final l in listings) l.accessories.isEmpty ? 'Not provided' : l.accessories.join(', ')]), // Compares "In the box" of each phone
                  _row('City', [for (final l in listings) l.sellerCity]), // Compares "City" of each phone
                  _row('Accepts', [for (final l in listings) l.paymentPreferences.join(', ')]), // Compares "Accepts" of each phone
                  TableRow( // One row of the table
                    children: [ // The items inside, in order
                      const SizedBox.shrink(), // Shows nothing
                      for (final l in listings) // Goes through the phones
                        Padding( // Adds empty space around its child
                          padding: const EdgeInsets.all(10), // Space inside, around the content: 10 on every side
                          child: OutlinedButton( // A button with only a border
                            style: OutlinedButton.styleFrom( // The look of the button
                              foregroundColor: AppColors.primary, // Text and icon colour: bright green
                              side: const BorderSide(color: AppColors.primary), // The line around the shape
                            ),
                            onPressed: () => Navigator.push( // What happens when the button is pressed
                              context, // Passes the current screen context
                              MaterialPageRoute(builder: (_) => ProductScreen(listing: l)), // Opens a new full screen
                            ),
                            child: const Text('View'), // Shows the text "View"
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
