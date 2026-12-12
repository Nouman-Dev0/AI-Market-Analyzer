import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../models/listing.dart';
import '../listing/product_screen.dart';

/// 2 or 3 phones side by side. The lowest price is marked.
class CompareScreen extends StatelessWidget {
  final List<Listing> listings;
  const CompareScreen({super.key, required this.listings});

  static const double _labelWidth = 110;
  static const double _colWidth = 150;

  TableRow _row(String label, List<String> values, {int? highlight}) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ),
        for (var i = 0; i < values.length; i++)
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              values[i],
              style: TextStyle(
                fontWeight: highlight == i ? FontWeight.w700 : FontWeight.w400,
                color: highlight == i ? AppColors.emerald : AppColors.ink,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // index of the cheapest phone
    var cheapest = 0;
    for (var i = 1; i < listings.length; i++) {
      if (listings[i].askingPrice < listings[cheapest].askingPrice) cheapest = i;
    }

    String opt(String? v) => (v == null || v.trim().isEmpty) ? 'Not provided' : v;

    final header = TableRow(
      children: [
        const SizedBox.shrink(),
        for (final l in listings)
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 100,
                    height: 100,
                    child: l.photoUrls.isEmpty
                        ? Container(color: AppColors.forestSoft, child: const Icon(Icons.phone_android, color: AppColors.forest))
                        : Image.network(
                            l.photoUrls.first,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(color: AppColors.forestSoft),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(l.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Compare phones')),
      body: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Table(
                columnWidths: {
                  0: const FixedColumnWidth(_labelWidth),
                  for (var i = 0; i < listings.length; i++) i + 1: const FixedColumnWidth(_colWidth),
                },
                border: const TableBorder(horizontalInside: BorderSide(color: AppColors.line)),
                defaultVerticalAlignment: TableCellVerticalAlignment.top,
                children: [
                  header,
                  _row('Price', [for (final l in listings) formatRs(l.askingPrice)], highlight: cheapest),
                  _row('Storage', [for (final l in listings) l.storage]),
                  _row('RAM', [for (final l in listings) opt(l.ram)]),
                  _row('PTA', [for (final l in listings) l.ptaStatus]),
                  _row('Condition', [for (final l in listings) l.condition]),
                  _row('Age', [for (final l in listings) l.ageRange]),
                  _row('Battery', [for (final l in listings) l.batteryHealth == null ? 'Not provided' : '${l.batteryHealth}%']),
                  _row('Known defects', [for (final l in listings) l.knownDefects]),
                  _row('In the box', [for (final l in listings) l.accessories.isEmpty ? 'Not provided' : l.accessories.join(', ')]),
                  _row('City', [for (final l in listings) l.sellerCity]),
                  _row('Accepts', [for (final l in listings) l.paymentPreferences.join(', ')]),
                  TableRow(
                    children: [
                      const SizedBox.shrink(),
                      for (final l in listings)
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.forest,
                              side: const BorderSide(color: AppColors.forest),
                            ),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => ProductScreen(listing: l)),
                            ),
                            child: const Text('View'),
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
