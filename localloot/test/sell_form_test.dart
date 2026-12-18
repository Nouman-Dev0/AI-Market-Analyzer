import 'dart:typed_data'; // Imports raw byte lists

import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/core/utils/validators.dart'; // Imports the validators
import 'package:localloot/core/widgets/app_text_field.dart'; // Imports the app text field
import 'package:localloot/models/listing.dart'; // Imports the listing data model
import 'package:localloot/screens/listing/sell_step_condition.dart'; // Imports the sell step condition
import 'package:localloot/services/listing_photo_storage.dart'; // Imports the listing photo storage
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

void main() { // The tests start here
  testWidgets('a required error goes away as soon as the field is filled', (tester) async { // Test: a required error goes away as soon as the field is filled
    final form = GlobalKey<FormState>(); // The form
    await tester.pumpWidget(MaterialApp( // Draws this widget in the test
      home: Scaffold( // The basic page layout
        body: Form( // Groups the fields so they can be checked together
          key: form, // Identifies this item
          child: Column(children: [ // Places the items below one another
            AppDropdown( // The app's standard dropdown
              label: 'Age', // The label: 'Age'
              value: null, // The current value: none
              items: const ['New', 'Old'], // The choices
              validator: (v) => Validators.required(v, 'Age'), // Checks the value before the form is sent
              onChanged: (_) {}, // Sets the action when the value changes
            ),
            AppTextField(label: 'Price', validator: (v) => Validators.price(v, 'Price')), // The app's standard text field
          ]),
        ),
      ),
    ));
    expect(find.textContaining('is required'), findsNothing); // Checks that 'is required' is not shown

    form.currentState!.validate(); // Checks the form
    await tester.pumpAndSettle(); // Draws frames until all animations end
    expect(find.text('Age is required'), findsOneWidget); // Checks that 'Age is required' is shown
    expect(find.text('Price is required'), findsOneWidget); // Checks that 'Price is required' is shown

    await tester.tap(find.byType(AppDropdown)); // Taps this item
    await tester.pumpAndSettle(); // Draws frames until all animations end
    await tester.tap(find.text('Old').last); // Taps this item
    await tester.pumpAndSettle(); // Draws frames until all animations end
    expect(find.text('Age is required'), findsNothing); // Checks that 'Age is required' is not shown
    expect(find.text('Price is required'), findsOneWidget); // Checks that 'Price is required' is shown

    await tester.enterText(find.byType(AppTextField), '98000'); // Types text into a field
    await tester.pumpAndSettle(); // Draws frames until all animations end
    expect(find.text('Price is required'), findsNothing); // Checks that 'Price is required' is not shown
  });

  testWidgets('ticking "No known defects" drops the defects error', (tester) async { // Test: ticking "No known defects" drops the defects error
    final form = GlobalKey<FormState>(); // The form
    final draft = ListingDraft(); // An empty listing form
    await tester.pumpWidget(MaterialApp( // Draws this widget in the test
      home: Scaffold( // The basic page layout
        body: SingleChildScrollView( // Makes the content scroll when it is too tall
          child: Form( // Groups the fields so they can be checked together
            key: form, // Identifies this item
            child: StatefulBuilder( // The content inside
              builder: (_, setState) => // Draws it again after a change
                  SellStepCondition(draft: draft, onChanged: () => setState(() {})), // The step about the condition
            ),
          ),
        ),
      ),
    ));
    form.currentState!.validate(); // Checks the form
    await tester.pumpAndSettle(); // Draws frames until all animations end
    expect(find.text('Known defects is required'), findsOneWidget); // Checks that 'Known defects is required' is shown

    await tester.ensureVisible(find.text('No known defects')); // Scrolls until it is visible
    await tester.tap(find.text('No known defects')); // Taps 'No known defects'
    await tester.pumpAndSettle(); // Draws frames until all animations end
    expect(find.text('Known defects is required'), findsNothing); // Checks that 'Known defects is required' is not shown
  });

  test('photo type comes from the bytes', () { // Test: photo type comes from the bytes
    expect(photoContentType(Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0])), 'image/jpeg'); // Checks that the result is as expected
    expect( // Checks that the result is as expected
      photoContentType( // Asks for the type of a photo
          Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0])), // that starts like a PNG
      'image/png', // Text used by this test
    );
    expect(photoContentType(Uint8List.fromList('GIF89a....'.codeUnits)), isNull); // Checks that the result is as expected
    expect(photoContentType(Uint8List(0)), isNull); // Checks that the result is as expected
  });
}
