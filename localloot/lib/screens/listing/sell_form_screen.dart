import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/error_state.dart';
import '../../models/listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/listing_provider.dart';
import 'listing_strength_bar.dart';
import 'sell_step_condition.dart';
import 'sell_step_phone.dart';
import 'sell_step_photos.dart';

/// Three-step Sell form. Pass [existing] to edit a listing instead.
class SellFormScreen extends StatefulWidget {
  final Listing? existing;
  const SellFormScreen({super.key, this.existing});

  @override
  State<SellFormScreen> createState() => _SellFormScreenState();
}

class _SellFormScreenState extends State<SellFormScreen> {
  static const _stepTitles = ['Phone details', 'Condition and price', 'Photos and post'];

  late final ListingDraft _draft;
  final _keys = [GlobalKey<FormState>(), GlobalKey<FormState>(), GlobalKey<FormState>()];
  int _step = 0;
  String? _photoError;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _draft = _editing ? ListingDraft.fromListing(widget.existing!) : ListingDraft();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ListingProvider>().actionError = null;
    });
  }

  void _refresh() => setState(() => _photoError = null);

  Future<void> _next() async {
    if (!_keys[_step].currentState!.validate()) return;
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    await _submit();
  }

  Future<void> _submit() async {
    if (_draft.photoCount < kMinPhotos) {
      setState(() => _photoError = 'Add at least $kMinPhotos photos.');
      return;
    }
    if (!_draft.aiConsent) {
      setState(() => _photoError = 'Please tick the box to confirm your details.');
      return;
    }
    setState(() => _photoError = null);

    final seller = context.read<AuthProvider>().user;
    if (seller == null) return;
    final lp = context.read<ListingProvider>();
    final ok = _editing
        ? await lp.updateListing(widget.existing!, _draft, seller)
        : await lp.createListing(_draft, seller);

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_editing ? 'Listing updated.' : 'Your phone is listed.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<ListingProvider>();
    final lastStep = _step == 2;

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit listing' : 'Sell your phone')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              children: [
                ListingStrengthBar(
                  strength: _draft.strength,
                  tip: _draft.nextTip ?? 'Great detail. Buyers and the AI have plenty to work with.',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Step ${_step + 1} of 3: ${_stepTitles[_step]}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 3,
                    minHeight: 6,
                    backgroundColor: AppColors.line,
                    color: AppColors.forest,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _keys[_step],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_step == 0) SellStepPhone(draft: _draft, onChanged: _refresh),
                    if (_step == 1) SellStepCondition(draft: _draft, onChanged: _refresh),
                    if (_step == 2) SellStepPhotos(draft: _draft, onChanged: _refresh),
                    if (_photoError != null) ...[
                      const SizedBox(height: 8),
                      InlineMessage(text: _photoError!),
                    ],
                    if (lp.actionError != null) ...[
                      const SizedBox(height: 8),
                      InlineMessage(text: lp.actionError!),
                    ],
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  if (_step > 0) ...[
                    Expanded(
                      child: AppButton(
                        label: 'Back',
                        outlined: true,
                        onPressed: lp.busy ? null : () => setState(() {
                                  _step--;
                                  _photoError = null;
                                }),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: lastStep ? (_editing ? 'Save changes' : 'Post listing') : 'Next',
                      accent: lastStep,
                      loading: lp.busy,
                      onPressed: _next,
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
