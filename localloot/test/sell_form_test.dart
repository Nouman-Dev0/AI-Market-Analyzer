import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/core/utils/validators.dart';
import 'package:localloot/core/widgets/app_text_field.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/screens/listing/sell_step_condition.dart';
import 'package:localloot/services/listing_photo_storage.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a required error goes away as soon as the field is filled', (tester) async {
    final form = GlobalKey<FormState>();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Form(
          key: form,
          child: Column(children: [
            AppDropdown(
              label: 'Age',
              value: null,
              items: const ['New', 'Old'],
              validator: (v) => Validators.required(v, 'Age'),
              onChanged: (_) {},
            ),
            AppTextField(label: 'Price', validator: (v) => Validators.price(v, 'Price')),
          ]),
        ),
      ),
    ));
    expect(find.textContaining('is required'), findsNothing);

    form.currentState!.validate();
    await tester.pumpAndSettle();
    expect(find.text('Age is required'), findsOneWidget);
    expect(find.text('Price is required'), findsOneWidget);

    await tester.tap(find.byType(AppDropdown));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Old').last);
    await tester.pumpAndSettle();
    expect(find.text('Age is required'), findsNothing);
    expect(find.text('Price is required'), findsOneWidget);

    await tester.enterText(find.byType(AppTextField), '98000');
    await tester.pumpAndSettle();
    expect(find.text('Price is required'), findsNothing);
  });

  testWidgets('ticking "No known defects" drops the defects error', (tester) async {
    final form = GlobalKey<FormState>();
    final draft = ListingDraft();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Form(
            key: form,
            child: StatefulBuilder(
              builder: (_, setState) =>
                  SellStepCondition(draft: draft, onChanged: () => setState(() {})),
            ),
          ),
        ),
      ),
    ));
    form.currentState!.validate();
    await tester.pumpAndSettle();
    expect(find.text('Known defects is required'), findsOneWidget);

    await tester.ensureVisible(find.text('No known defects'));
    await tester.tap(find.text('No known defects'));
    await tester.pumpAndSettle();
    expect(find.text('Known defects is required'), findsNothing);
  });

  test('photo type comes from the bytes', () {
    expect(photoContentType(Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0])), 'image/jpeg');
    expect(
      photoContentType(
          Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0])),
      'image/png',
    );
    expect(photoContentType(Uint8List.fromList('GIF89a....'.codeUnits)), isNull);
    expect(photoContentType(Uint8List(0)), isNull);
  });
}
