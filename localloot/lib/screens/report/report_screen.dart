
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/constants.dart'; // Imports the constants
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../core/widgets/loading_shimmer.dart'; // Imports the loading shimmer
import '../../models/ai_analysis.dart'; // Imports the AI analysis data model
import '../../models/deal_report.dart'; // Imports the deal report data model
import '../../models/listing.dart'; // Imports the listing data model
import '../../providers/analysis_provider.dart'; // Imports the analysis provider
import '../../services/gemini_service.dart'; // Imports the gemini service
import '../../services/service_registry.dart'; // Imports the service registry

/// Displays the combined AI and market-price Deal Report.
class ReportScreen extends StatefulWidget { // The report screen widget; it can change while open
  final Listing listing; // Holds the listing

  const ReportScreen({ // Constructor; its values are listed below
    super.key, // The widget key, passed to the parent
    required this.listing, // The listing (required)
  });

  @override // Replaces the version from the parent class
  State<ReportScreen> createState() => _ReportScreenState(); // Creates the state object for this widget
}

class _ReportScreenState extends State<ReportScreen> { // The changing state of the report screen
  late Future<DealReport> _report = _load(); // Starts making the report at once

  Future<DealReport> _load() { // Asks for the report
    return context.read<AnalysisProvider>().report(widget.listing); // Gets it from the report state
  }

  void _retry() { // Tries again after an error
    setState(() { // Changes the values and redraws the screen
      _report = _load(); // Asks for a new report
    });
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar( // The bar at the top of the screen
        title: const Text('AI Deal Report'), // Shows the text "AI Deal Report"
      ),
      body: FutureBuilder<DealReport>( // The main content of the page
        future: _report, // The report that is being made
        builder: (context, snapshot) { // Builds the widget
          if (snapshot.connectionState != ConnectionState.done) { // While the report is not ready
            return const _Loading(); // Shows the loading view
          }

          final error = snapshot.error; // The error, if it failed

          if (error != null) { // When the error is there
            return ErrorState( // Returns the widget: shown when loading failed, with a retry button
              message: errorMessage(error), // The message to show
              onRetry: _canRetry(error) ? _retry : null, // What happens when the user tries again
            );
          }

          return _Report( // Shows the finished report
            listing: widget.listing, // Sets the listing
            report: snapshot.requireData, // The finished report
          );
        },
      ),
    );
  }

  bool _canRetry(Object error) => // Whether trying again can help
      error is! AiAnalysisException || // Other errors can be tried again
      (error.error != AiAnalysisError.listingUnavailable && // Not when the listing is gone,
          error.error != AiAnalysisError.limitReached); // and not when the daily limit is reached
}

class _Loading extends StatelessWidget { // The loading widget; it holds no changing state
  const _Loading(); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return ListView( // Returns the widget: a scrolling list
      padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
      children: const [ // The items inside, in order
        Text( // Shows a piece of text
          'Preparing your Deal Report. This may take up to a minute.', // The text to show
          textAlign: TextAlign.center, // How the text lines up: center
          style: TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
        ),
        SizedBox(height: 16), // Empty space, 16 high
        ShimmerBox(height: 130, radius: 14), // Grey box shown while loading
        SizedBox(height: 14), // Empty space, 14 high
        ShimmerBox(height: 130, radius: 14), // Grey box shown while loading
        SizedBox(height: 14), // Empty space, 14 high
        ShimmerBox(height: 130, radius: 14), // Grey box shown while loading
      ],
    );
  }
}

class _Report extends StatelessWidget { // The report widget; it holds no changing state
  final Listing listing; // Holds the listing
  final DealReport report; // Holds the report

  const _Report({ // Constructor; its values are listed below
    required this.listing, // The listing (required)
    required this.report, // The report (required)
  });

  Color _verdictColor(Verdict verdict) { // The colour of a verdict
    switch (verdict) { // Checks which verdict it is
      case Verdict.mustBuy: // When it is "must buy"
      case Verdict.canBuy: // When it is "can buy"
        return AppColors.primary; // Green for a very good deal
      case Verdict.notRecommended: // When it is "not recommended"
        return AppColors.danger; // Red for a bad deal
      case Verdict.insufficientInformation: // When it is "insufficient information"
        return AppColors.accent; // Orange for everything else
    }
  }

  String _photoNote() { // Says how many photos were checked
    final count = report.imagesAnalyzed; // The number of checked photos
    if (count == 0) { // When no photo was checked
      return 'No photos were checked. The AI only read the seller\'s description.'; // Text without photos
    }
    final checked = 'The AI checked $count ${count == 1 ? 'photo' : 'photos'}.'; // Text with the number of photos
    return report.imageStatus == ImageStatus.partial.name // Whether some photos failed
        ? '$checked Some photos could not be checked.' // Adds a note about the others
        : checked; // Otherwise only the number
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return ListView( // Returns the widget: a scrolling list
      padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
      children: [ // The items inside, in order
        _Summary(listing: listing), // The phone and its main details

        const SizedBox(height: 16), // Empty space, 16 high

        _VerdictCard( // The box with the verdict
          report: report, // Passes on the report
          color: _verdictColor(report.verdict), // Colour
        ),

        const SizedBox(height: 14), // Empty space, 14 high

        _PriceCard( // The box with the price comparison
          askingPrice: listing.askingPrice, // Sets the price the seller asks
          minPrice: report.priceRangeMin, // Sets the lowest price of the range
          maxPrice: report.priceRangeMax, // Sets the highest price of the range
          comparableCount: report.comparableCount, // Sets how many prices were compared
          dataFreshness: report.dataFreshness, // Sets how recent the prices are
          message: report.priceMessage, // The message to show
        ),

        const SizedBox(height: 12), // Empty space, 12 high

        InlineMessage(text: _photoNote(), isError: false), // A small message box inside the page

        if (report.imagesAnalyzed > 0) // Only when photos were checked
          _Section( // One section with a list
            icon: Icons.visibility_outlined, // The icon: visibility icon
            title: 'What the photos appear to show', // The title: 'What the photos appear to show'
            items: report.conditionNotes, // The choices
            emptyText: 'The AI had nothing to point out. ' // Text when the list is empty
                'That does not mean the phone has no defects.', // The text to show
          ),

        _Section( // One section with a list
          icon: Icons.compare_arrows_rounded, // The icon: compare arrows icon
          title: 'Possible mismatches', // The title: 'Possible mismatches'
          items: report.possibleMismatches, // The choices
          emptyText: 'The AI did not notice any. It can miss things.', // Empty text: 'The AI did not notice any. It can miss things.'
        ),

        _Section( // One section with a list
          icon: Icons.help_outline_rounded, // The icon: help icon
          title: 'Claims that could not be verified', // The title: 'Claims that could not be verified'
          items: report.unverifiedClaims, // The choices
          emptyText: 'No unverified claims were returned. ' // Text when the list is empty
              'Still confirm the details with the seller.', // The text to show
        ),

        for (final (icon, title, items) in [ // Goes through the advice lists
          (Icons.checklist_rounded, 'Check in person', report.checklist), // Things to check in person
          (Icons.chat_bubble_outline_rounded, 'Ask the seller', report.questions), // Questions for the seller
          (Icons.handshake_outlined, 'Negotiation tips', report.negotiationTips), // Tips for a lower price
          (Icons.shield_outlined, 'Stay safe', report.safetyTips), // Safety advice
        ])
          if (items.isNotEmpty) _Section(icon: icon, title: title, items: items), // Shows the list only when it has items

        const SizedBox(height: 8), // Empty space, 8 high

        const Text( // Shows a piece of text
          'This is an estimated, preliminary buying assessment. ' // The text to show
          'Market prices are based on available asking-price data, ' // The text to show
          'not confirmed sales. AI observations can be wrong. ' // The text to show
          'Always inspect the phone and verify its details in person.', // The text to show
          textAlign: TextAlign.center, // How the text lines up: center
          style: TextStyle( // Size, weight and colour of the text
            color: AppColors.textMuted, // Colour: muted cream
            fontSize: 12, // Text size: 12
            height: 1.5, // Space between the lines of the text
          ),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget { // The summary widget; it holds no changing state
  final Listing listing; // Holds the listing

  const _Summary({ // Constructor; its values are listed below
    required this.listing, // The listing (required)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final battery = listing.batteryHealth; // The battery health, if given

    final details = [ // The short details below the name
      listing.condition, // The condition
      listing.ptaStatus, // The PTA status
      listing.ageRange, // The age
      if (battery != null) 'Battery $battery%', // The battery, when it is known
    ].where((text) => text.isNotEmpty).join(' · '); // Leaves out empty values and joins the rest

    return Column( // Returns the widget: places the items below one another
      crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
      children: [ // The items inside, in order
        Text( // Shows a piece of text
          listing.title, // The name of the phone
          style: const TextStyle( // Size, weight and colour of the text
            fontSize: 18, // Text size: 18
            fontWeight: FontWeight.w700, // How bold the text is: weight 700
          ),
        ),
        if (details.isNotEmpty) ...[ // Only when there are details
          const SizedBox(height: 4), // Empty space, 4 high
          Text( // Shows a piece of text
            'Seller says: $details', // The text to show
            style: const TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
          ),
        ],
      ],
    );
  }
}

class _VerdictCard extends StatelessWidget { // The verdict card widget; it holds no changing state
  final DealReport report; // Holds the report
  final Color color; // Holds the color

  const _VerdictCard({ // Constructor; its values are listed below
    required this.report, // The report (required)
    required this.color, // The color (required)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Container( // Returns the widget: a box that can have colour, size and padding
      width: double.infinity, // Width: all the space there is
      padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: color.withValues(alpha: 0.08), // Colour
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all( // The line around it
          color: color.withValues(alpha: 0.35), // Colour
        ),
      ),
      child: Column( // Places the items below one another
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          const Text( // Shows a piece of text
            'PRELIMINARY BUYING VERDICT', // The text to show
            style: TextStyle( // Size, weight and colour of the text
              fontSize: 11, // Text size: 11
              fontWeight: FontWeight.w700, // How bold the text is: weight 700
              color: AppColors.textMuted, // Colour: muted cream
            ),
          ),
          const SizedBox(height: 8), // Empty space, 8 high
          Text( // Shows a piece of text
            report.verdict.label, // The name of the verdict
            style: TextStyle( // Size, weight and colour of the text
              fontSize: 22, // Text size: 22
              fontWeight: FontWeight.w800, // How bold the text is: weight 800
              color: color, // Colour
            ),
          ),
          const SizedBox(height: 6), // Empty space, 6 high
          const Text( // Shows a piece of text
            'Decided by fixed rules, for these reasons:', // The text to show
            style: TextStyle(height: 1.4), // Size, weight and colour of the text
          ),
          for (final text in report.positives) // Goes through the good points
            _Reason(icon: Icons.check_circle_outline, color: AppColors.primary, text: text), // A good point with a green tick
          for (final text in report.concerns) // Goes through the concerns
            _Reason(icon: Icons.error_outline, color: AppColors.accent, text: text), // A concern with an orange mark
        ],
      ),
    );
  }
}

class _Reason extends StatelessWidget { // The reason widget; it holds no changing state
  final IconData icon; // Holds the icon
  final Color color; // Holds the color
  final String text; // Holds the text (text)

  const _Reason({ // Constructor; its values are listed below
    required this.icon, // The icon (required)
    required this.color, // The color (required)
    required this.text, // The text (required)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Padding( // Returns the widget: adds empty space around its child
      padding: const EdgeInsets.only(top: 8), // Space inside, around the content
      child: Row( // Places the items side by side
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          Icon(icon, color: color, size: 18), // Shows an icon
          const SizedBox(width: 8), // Empty space, 8 wide
          Expanded(child: Text(text, style: const TextStyle(height: 1.4))), // Takes the space that is left
        ],
      ),
    );
  }
}

class _PriceCard extends StatelessWidget { // The price card widget; it holds no changing state
  final int askingPrice; // Holds the price the seller asks (whole number)
  final int? minPrice; // Holds the lowest price of the range (whole number, may be empty)
  final int? maxPrice; // Holds the highest price of the range (whole number, may be empty)
  final int? comparableCount; // Holds how many prices were compared (whole number, may be empty)
  final String? dataFreshness; // Holds how recent the prices are (text, may be empty)
  final String? message; // Holds the message (text, may be empty)

  const _PriceCard({ // Constructor; its values are listed below
    required this.askingPrice, // The price the seller asks (required)
    required this.minPrice, // The lowest price of the range (required)
    required this.maxPrice, // The highest price of the range (required)
    required this.comparableCount, // How many prices were compared (required)
    required this.dataFreshness, // How recent the prices are (required)
    required this.message, // The message (required)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final hasRange = minPrice != null && maxPrice != null; // Whether there is a price range

    return Container( // Returns the widget: a box that can have colour, size and padding
      width: double.infinity, // Width: all the space there is
      padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.card, // Colour: dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all(color: AppColors.line), // The line around it
      ),
      child: Column( // Places the items below one another
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          const Text( // Shows a piece of text
            'MARKET PRICE COMPARISON', // The text to show
            style: TextStyle( // Size, weight and colour of the text
              fontSize: 11, // Text size: 11
              fontWeight: FontWeight.w700, // How bold the text is: weight 700
              color: AppColors.textMuted, // Colour: muted cream
            ),
          ),
          const SizedBox(height: 14), // Empty space, 14 high

          _PriceRow( // One price with its label
            label: 'Seller asking price', // The label: 'Seller asking price'
            value: formatRs(askingPrice), // The current value
          ),

          const Divider(height: 24), // A thin line between items

          if (hasRange) ...[ // When there is a price range
            _PriceRow( // One price with its label
              label: 'Estimated minimum', // The label: 'Estimated minimum'
              value: formatRs(minPrice!), // The current value
            ),
            const SizedBox(height: 10), // Empty space, 10 high
            _PriceRow( // One price with its label
              label: 'Estimated maximum', // The label: 'Estimated maximum'
              value: formatRs(maxPrice!), // The current value
            ),
          ] else // Otherwise
            const Text( // Shows a piece of text
              'No reliable market price range is currently available ' // The text to show
              'for this phone.', // The text to show
              style: TextStyle(height: 1.4), // Size, weight and colour of the text
            ),

          if (message != null) ...[ // Only when there is a note
            const SizedBox(height: 12), // Empty space, 12 high
            Text(message!, style: const TextStyle(height: 1.4)), // Shows a piece of text
          ],

          if (hasRange && comparableCount != null) ...[ // Only when the number of prices is known
            const SizedBox(height: 12), // Empty space, 12 high
            Text( // Shows a piece of text
              'Source advertisements: $comparableCount', // The text to show
              style: const TextStyle( // Size, weight and colour of the text
                fontSize: 12, // Text size: 12
                color: AppColors.textMuted, // Colour: muted cream
              ),
            ),
          ],

          if (hasRange && dataFreshness != null) ...[ // Only when the age of the prices is known
            const SizedBox(height: 4), // Empty space, 4 high
            Text( // Shows a piece of text
              'Dataset: $dataFreshness', // The text to show
              style: const TextStyle( // Size, weight and colour of the text
                fontSize: 12, // Text size: 12
                color: AppColors.textMuted, // Colour: muted cream
              ),
            ),
          ],

          if (hasRange) ...[ // When there is a price range
            const SizedBox(height: 12), // Empty space, 12 high
            const Text( // Shows a piece of text
              'Asking prices for the same model, storage and PTA status. ' // The text to show
              'The condition of each phone may differ.', // The text to show
              style: TextStyle( // Size, weight and colour of the text
                fontSize: 12, // Text size: 12
                color: AppColors.textMuted, // Colour: muted cream
                height: 1.4, // Space between the lines of the text
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget { // The price row widget; it holds no changing state
  final String label; // Holds the label (text)
  final String value; // Holds the value (text)

  const _PriceRow({ // Constructor; its values are listed below
    required this.label, // The label (required)
    required this.value, // The value (required)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Row( // Returns the widget: places the items side by side
      mainAxisAlignment: MainAxisAlignment.spaceBetween, // How items are spread along the main direction: space between
      children: [ // The items inside, in order
        Expanded( // Takes the space that is left
          child: Text( // Shows a piece of text
            label, // Shows the label
            style: const TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
          ),
        ),
        const SizedBox(width: 8), // Empty space, 8 wide
        Text( // Shows a piece of text
          value, // The value on the right
          style: const TextStyle(fontWeight: FontWeight.w700), // Size, weight and colour of the text
        ),
      ],
    );
  }
}

/// One titled list, or [emptyText] when there is nothing to list.
class _Section extends StatelessWidget { // The section widget; it holds no changing state
  final IconData icon; // Holds the icon
  final String title; // Holds the title (text)
  final List<String> items; // Holds the items (list of texts)
  final String? emptyText; // Holds the empty text (text, may be empty)

  const _Section({ // Constructor; its values are listed below
    required this.icon, // The icon (required)
    required this.title, // The title (required)
    required this.items, // The items (required)
    this.emptyText, // The empty text (optional)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Container( // Returns the widget: a box that can have colour, size and padding
      width: double.infinity, // Width: all the space there is
      margin: const EdgeInsets.only(bottom: 14), // Space outside the box
      padding: const EdgeInsets.all(14), // Space inside, around the content: 14 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.card, // Colour: dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all(color: AppColors.line), // The line around it
      ),
      child: Column( // Places the items below one another
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          Row( // Places the items side by side
            children: [ // The items inside, in order
              Icon(icon, color: AppColors.primary), // Shows an icon
              const SizedBox(width: 10), // Empty space, 10 wide
              Expanded( // Takes the space that is left
                child: Text( // Shows a piece of text
                  title, // The title of the section
                  style: const TextStyle(fontWeight: FontWeight.w700), // Size, weight and colour of the text
                ),
              ),
            ],
          ),
          if (items.isEmpty && emptyText != null) // When the list is empty
            Padding( // Adds empty space around its child
              padding: const EdgeInsets.only(top: 8), // Space inside, around the content
              child: Text( // Shows a piece of text
                emptyText!, // Shows the replacement text
                style: const TextStyle(height: 1.4), // Size, weight and colour of the text
              ),
            ),
          for (final item in items) // Goes through the list
            Padding( // Adds empty space around its child
              padding: const EdgeInsets.only(top: 8), // Space inside, around the content
              child: Row( // Places the items side by side
                crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
                children: [ // The items inside, in order
                  const Text('•  '), // A bullet point
                  Expanded( // Takes the space that is left
                    child: Text( // Shows a piece of text
                      item, // Shows this item
                      style: const TextStyle(height: 1.4), // Size, weight and colour of the text
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
