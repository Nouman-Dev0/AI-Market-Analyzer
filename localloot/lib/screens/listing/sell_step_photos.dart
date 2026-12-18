
import 'dart:io'; // Imports files and network errors

import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:image_picker/image_picker.dart'; // Imports the camera and gallery picker

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../models/listing.dart'; // Imports the listing data model

/// Step 3 of 3: photos, a preview of the card, and the AI notice.
class SellStepPhotos extends StatelessWidget { // The sell step photos widget; it holds no changing state
  final ListingDraft draft; // Holds the unsaved form values
  final VoidCallback onChanged; // Holds the action when the value changes (action)

  const SellStepPhotos({ // Constructor; its values are listed below
    super.key, // The widget key, passed to the parent
    required this.draft, // The unsaved form values (required)
    required this.onChanged, // The action when the value changes (required)
  });

  Future<void> _addPhotos(BuildContext context) async { // Handles "add photos" when the user asks for it
    final source = await showModalBottomSheet<ImageSource>( // Asks: camera or gallery?
      context: context, // Where it is shown
      builder: (ctx) => SafeArea( // Builds the widget
        child: Column( // Places the items below one another
          mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
          children: [ // The items inside, in order
            ListTile( // A row with an icon, title and arrow
              leading: const Icon(Icons.photo_camera_outlined), // Shows the photo camera icon
              title: const Text('Take a photo'), // Shows the text "Take a photo"
              onTap: () => Navigator.pop(ctx, ImageSource.camera), // What happens on a tap
            ),
            ListTile( // A row with an icon, title and arrow
              leading: const Icon(Icons.photo_library_outlined), // Shows the photo library icon
              title: const Text('Choose from gallery'), // Shows the text "Choose from gallery"
              onTap: () => Navigator.pop(ctx, ImageSource.gallery), // What happens on a tap
            ),
          ],
        ),
      ),
    );

    if (source == null) return; // Stops when the source is missing

    final picker = ImagePicker(); // The tool that opens camera and gallery
    final room = kMaxPhotos - draft.photoCount; // How many photos can still be added

    if (room <= 0) return; // Stops when there is no room

    if (source == ImageSource.camera) { // The user chose the camera
      final x = await picker.pickImage( // Opens the camera
        source: ImageSource.camera, // Takes a new photo
        imageQuality: 80, // Makes the photo file smaller
        maxWidth: 1600, // Makes photos at most 1600 pixels wide
      );

      if (x != null) { // When a photo was chosen
        draft.newPhotos.add(x); // Adds the photo to the form
      }
    } else { // Otherwise
      final picked = await picker.pickMultiImage( // Opens the gallery for several photos
        imageQuality: 80, // Makes the photo file smaller
        maxWidth: 1600, // Makes photos at most 1600 pixels wide
      );

      for (final x in picked.take(room)) { // Adds only as many as there is room for
        draft.newPhotos.add(x); // Adds the photo to the form
      }
    }

    onChanged(); // Tells the form that a value changed
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final tiles = <Widget>[ // The small photo boxes
      for (var i = 0; i < draft.existingPhotoUrls.length; i++) // Goes through the photos already uploaded
        _PhotoTile( // One small photo with a remove button
          image: Image.network( // Shows an image
            draft.existingPhotoUrls[i], // The link of this photo
            fit: BoxFit.cover, // How the image fills its space: cover
            errorBuilder: (context, error, stackTrace) { // Shown when the image cannot load
              return const Icon(Icons.broken_image_outlined); // Returns the widget: shows the broken image icon
            },
          ),
          onRemove: () { // Runs when the remove button is tapped
            draft.existingPhotoUrls.removeAt(i); // Removes the uploaded photo
            onChanged(); // Tells the form that a value changed
          },
        ),

      for (var i = 0; i < draft.newPhotos.length; i++) // Goes through the newly picked photos
        _PhotoTile( // One small photo with a remove button
          image: Image.file( // Shows an image
            File(draft.newPhotos[i].path), // The file of this photo
            fit: BoxFit.cover, // How the image fills its space: cover
          ),
          onRemove: () { // Runs when the remove button is tapped
            draft.newPhotos.removeAt(i); // Removes the new photo
            onChanged(); // Tells the form that a value changed
          },
        ),

      if (draft.photoCount < kMaxPhotos) // Only when more photos are allowed
        InkWell( // Reacts to taps with a ripple effect
          onTap: () => _addPhotos(context), // What happens on a tap
          borderRadius: BorderRadius.circular(12), // Rounds the corners: radius 12
          child: Container( // A box that can have colour, size and padding
            decoration: BoxDecoration( // Colour, border and corners of a box
              color: AppColors.card, // Colour: dark green
              borderRadius: BorderRadius.circular(12), // Rounds the corners: radius 12
              border: Border.all( // The line around it
                color: AppColors.primary, // Colour: bright green
                width: 1.5, // Width: 1.5
              ),
            ),
            child: const Column( // Places the items below one another
              mainAxisAlignment: MainAxisAlignment.center, // How items are spread along the main direction: center
              children: [ // The items inside, in order
                Icon( // Shows an icon
                  Icons.add_a_photo_outlined, // The camera icon with a plus
                  color: AppColors.primary, // Colour: bright green
                ),
                SizedBox(height: 4), // Empty space, 4 high
                Text( // Shows a piece of text
                  'Add', // Text of the add button
                  style: TextStyle( // Size, weight and colour of the text
                    color: AppColors.primary, // Colour: bright green
                    fontSize: 12, // Text size: 12
                  ),
                ),
              ],
            ),
          ),
        ),
    ];

    return Column( // Returns the widget: places the items below one another
      crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
      children: [ // The items inside, in order
        Text( // Shows a piece of text
          'Photos', // The text to show
          style: AppTheme.heading(size: 22), // How it looks
        ),
        const SizedBox(height: 4), // Empty space, 4 high
        Text( // Shows a piece of text
          'Add $kMinPhotos to $kMaxPhotos photos ' // The text to show
          '(${draft.photoCount} added): front, back, screen turned on, ' // The text to show
          'and any damage.', // The text to show
          style: const TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
        ),
        const SizedBox(height: 14), // Empty space, 14 high
        GridView.count( // A scrolling grid
          crossAxisCount: 3, // How many columns: 3
          mainAxisSpacing: 10, // Space between rows: 10
          crossAxisSpacing: 10, // Space between columns: 10
          shrinkWrap: true, // Takes only the space it needs: yes
          physics: const NeverScrollableScrollPhysics(), // How scrolling behaves
          children: tiles, // The items inside, in order
        ),
        const SizedBox(height: 22), // Empty space, 22 high
        Text( // Shows a piece of text
          'Preview', // The text to show
          style: AppTheme.heading(size: 18), // How it looks
        ),
        const SizedBox(height: 8), // Empty space, 8 high
        _PreviewCard(draft: draft), // Shows how the listing will look
        const SizedBox(height: 16), // Empty space, 16 high
        CheckboxListTile( // A row with a tick box
          contentPadding: EdgeInsets.zero, // Space inside the field: none
          controlAffinity: ListTileControlAffinity.leading, // Puts the tick box on the left
          activeColor: AppColors.primary, // Active color: bright green
          value: draft.aiConsent, // The current value
          onChanged: (v) { // What happens when the value changes
            draft.aiConsent = v ?? false; // Saves whether the seller agreed
            onChanged(); // Tells the form that a value changed
          },
          title: const Text( // Shows a piece of text
            'I confirm the photos and details are accurate. ' // The text to show
            'They may be analysed by an AI service to create a Deal Report.', // The text to show
            style: TextStyle(fontSize: 13.5), // Size, weight and colour of the text
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget { // The photo tile widget; it holds no changing state
  final Widget image; // Holds the image
  final VoidCallback onRemove; // What to do when it is removed

  const _PhotoTile({ // Constructor; its values are listed below
    required this.image, // The image (required)
    required this.onRemove, // What to do when it is removed (required)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Stack( // Returns the widget: places the items on top of one another
      fit: StackFit.expand, // How the image fills its space
      children: [ // The items inside, in order
        ClipRRect( // Cuts the child to rounded corners
          borderRadius: BorderRadius.circular(12), // Rounds the corners: radius 12
          child: image, // The content inside
        ),
        Positioned( // Puts the child at an exact place in the stack
          top: 4, // Distance from the top: 4
          right: 4, // Distance from the right: 4
          child: InkWell( // Reacts to taps with a ripple effect
            onTap: onRemove, // What happens on a tap
            child: Container( // A box that can have colour, size and padding
              padding: const EdgeInsets.all(3), // Space inside, around the content: 3 on every side
              decoration: const BoxDecoration( // Colour, border and corners of a box
                color: AppColors.background, // Colour: near-black green
                shape: BoxShape.circle, // The outline shape
              ),
              child: const Icon( // Shows an icon
                Icons.close, // The cross icon
                size: 16, // Size: 16
                color: AppColors.text, // Colour: cream
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// How the listing will look in the Home grid.
class _PreviewCard extends StatelessWidget { // The preview card widget; it holds no changing state
  final ListingDraft draft; // Holds the unsaved form values

  const _PreviewCard({required this.draft}); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    Widget photo = Container( // A grey box while there is no photo
      height: 150, // Height: 150
      color: AppColors.raised, // Colour: lighter dark green
      alignment: Alignment.center, // Where the child is placed: center
      child: const Icon( // Shows an icon
        Icons.phone_android, // The phone icon
        size: 48, // Size: 48
        color: AppColors.primary, // Colour: bright green
      ),
    );

    if (draft.newPhotos.isNotEmpty) { // Uses a newly picked photo first
      photo = SizedBox( // A box for the photo
        height: 150, // Height: 150
        width: double.infinity, // Width: all the space there is
        child: Image.file( // Shows an image
          File(draft.newPhotos.first.path), // The first new photo
          fit: BoxFit.cover, // How the image fills its space: cover
        ),
      );
    } else if (draft.existingPhotoUrls.isNotEmpty) { // Otherwise a photo that is already uploaded
      photo = SizedBox( // A box for the photo
        height: 150, // Height: 150
        width: double.infinity, // Width: all the space there is
        child: Image.network( // Shows an image
          draft.existingPhotoUrls.first, // The first uploaded photo
          fit: BoxFit.cover, // How the image fills its space: cover
          errorBuilder: (context, error, stackTrace) { // Shown when the image cannot load
            return const Icon(Icons.broken_image_outlined); // Returns the widget: shows the broken image icon
          },
        ),
      );
    }

    final name = '${draft.brand} ${draft.model} ${draft.storage}'.trim(); // The name of the phone

    return Container( // Returns the widget: a box that can have colour, size and padding
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.card, // Colour: dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all(color: AppColors.line), // The line around it
      ),
      clipBehavior: Clip.antiAlias, // Cuts off anything outside the corners
      child: Column( // Places the items below one another
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          photo, // Passes on the photo
          Padding( // Adds empty space around its child
            padding: const EdgeInsets.all(12), // Space inside, around the content: 12 on every side
            child: Column( // Places the items below one another
              crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
              children: [ // The items inside, in order
                Text( // Shows a piece of text
                  draft.askingPrice == null // When no price was typed yet
                      ? 'Rs. -' // Shows an empty price
                      : formatRs(draft.askingPrice!), // Shows the price with commas
                  style: const TextStyle( // Size, weight and colour of the text
                    fontWeight: FontWeight.w700, // How bold the text is: weight 700
                    fontSize: 17, // Text size: 17
                  ),
                ),
                const SizedBox(height: 2), // Empty space, 2 high
                Text(name.isEmpty ? 'Your phone' : name), // Shows a piece of text
                const SizedBox(height: 2), // Empty space, 2 high
                Text( // Shows a piece of text
                  [ // The short details below the price
                    draft.condition, // The condition
                    draft.ageRange, // The age
                  ].where((s) => s.isNotEmpty).join(' - '), // Leaves out empty values and joins the rest
                  style: const TextStyle( // Size, weight and colour of the text
                    color: AppColors.textMuted, // Colour: muted cream
                    fontSize: 12.5, // Text size: 12.5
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
