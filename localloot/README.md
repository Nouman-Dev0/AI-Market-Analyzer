# LocalLoot - Hassan's part (app side)

LocalLoot is a second-hand phone marketplace with an AI Deal Report.
This folder holds everything on the **app side**: theme, models, the services
contract, state (Provider), auth, the Sell form, My Listings and the orders flow.

## Setup

1. Copy the `lib/` folder from this zip into your Flutter project
   (`flutter create local_loot`), replacing the generated `lib/main.dart`.
2. Add the packages:

       flutter pub add provider image_picker google_fonts shimmer

3. `flutter pub get`, then `flutter run`.

Notes: `google_fonts` downloads the fonts on first run, so the first launch
needs internet. On iOS, `image_picker` also needs camera and photo-library
descriptions in `Info.plist`.

## AI Deal Report

The app holds no AI key and needs no extra run options: use plain `flutter run`.
It sends a listing id to the `analyzeListing` Cloud Function, which calls Gemini.
Until that function is deployed, or run locally, the report shows an error.
Setup, including where the Gemini key goes and how to run it for free on your own
computer, is in `functions/README.md`.

Never put a Gemini key in `.env`, `--dart-define` or any Dart file: whatever is
built into the app can be read by anyone who has the APK.

## What works now, and what does not

The screens, forms, validation, navigation and state all run. The real
backend is not connected yet, so actions such as signup show a plain
"backend is not connected yet" message instead of pretending to succeed.
That is on purpose: no dummy data anywhere. The storage and AI duo plug in the
real services (below) and everything starts working without touching a screen.

## Folder map

    lib/
      main.dart                 app start + providers
      core/                     theme, colours, constants, validators, shared widgets
      models/                   AppUser, Listing (+ ListingDraft, ListingFilter), Order, DealReport
      services/                 CONTRACT (abstract classes) + service_registry.dart
      providers/                auth, listing, order state
      screens/
        auth/                   auth_gate, signup, verify email, login
        main_shell.dart         bottom bar with Sell in the middle
        listing/                Sell form (3 steps), strength bar, My Listings
        orders/                 buy request sheet, My Orders, order details, receipt upload

Rule for everyone: screens never call Firebase. Screens call providers,
providers call the services in `ServiceRegistry`.

## For the storage + AI duo

Implement the abstract classes in `lib/services/` and plug them in inside
`main()` (before `runApp`) through `ServiceRegistry`:

    ServiceRegistry.auth = FirebaseAuthService();      // AuthService
    ServiceRegistry.listings = FirestoreListingService(); // ListingService
    ServiceRegistry.orders = FirestoreOrderService();  // OrderService
    ServiceRegistry.reports = AiReportService();       // ReportService (AI duo)

- On any failure throw `Exception('Plain message for the user')`. The app shows
  the text as it is, so turn Firebase error codes into friendly sentences.
- Phone numbers arrive already normalised (03001234567).
- Receipts must be private: only the buyer and seller of that order can read them.
- When an order becomes `completed`, set its listing to `ListingStatus.sold`.
- `ListingFilter.query` is free text (brand, model, storage). Firestore has no
  built-in text search, so use a keywords field or filter in the app.
- The AI duo builds the report screen from `DealReport` and opens it from the
  product page's "Get AI Deal Report" button (`ReportService.getReport(listingId)`).
  Verdict colours are in `AppColors`; use `Verdict.label` plus an icon so the
  verdict never depends on colour alone.

## For the partner (Home, search, product page, Saved, Profile)

- Replace the three `_PartnerSlot` widgets in `screens/main_shell.dart`
  (Home, Saved, Profile), one line each.
- Read data from `ListingProvider` (`loadFeed`, `feed`, `filter`, `loadSaved`,
  `savedIds`, `toggleSaved`) and `AuthProvider` (`user`, `changePassword`,
  `updateProfile`, `signOut`).
- Product page: call `showBuyRequestSheet(context, listing)` from the Buy
  request button. Show `listing.sellerPhone` only after Call or WhatsApp is tapped.
- Profile: link "My Orders" to `MyOrdersScreen()`.
- Use `AppColors`, `AppTheme.heading(...)` and the shared widgets in
  `core/widgets/` so every screen looks like one app.

## Suggested commits (Hassan)

1. Setup: `core/`, `models/`, `services/`, `main.dart` skeleton
2. Auth: `providers/auth_provider.dart`, `screens/auth/`
3. Sell form: `screens/listing/` (sell_form, three steps, strength bar), `listing_provider.dart`
4. My Listings: `screens/listing/my_listings_screen.dart`, `screens/main_shell.dart`
5. Orders: `providers/order_provider.dart`, `screens/orders/`
