<img src="assets/images/splash.png" alt="LocalLoot" width="280">

LocalLoot is an Android marketplace for used phones. Its main feature is the **AI Deal
Report**: for any listing, it shows whether the price looks fair, what the photos
appear to show, what could not be verified, and what to check before paying.

LocalLoot supports a buyer's decision. It does not replace inspecting the phone in
person, and it cannot guarantee a safe deal.

## Features

**Sellers** can post a phone with 3 to 6 photos, edit it, mark it as sold or delete it.

**Buyers** can search and filter listings, save phones, call or WhatsApp the seller, and
open the AI Deal Report.

**Accounts** use email and password. The email address is verified once, after signup.

## The AI Deal Report

| Section | What the buyer sees |
| --- | --- |
| Verdict | Must Buy, Can Buy, Not Recommended or Insufficient Information, with reasons |
| Price check | The estimated range, how many phones it is based on and how recent they are |
| Photos and mismatches | What the photos appear to show, and where they may contradict the listing |
| Unverified claims | What the seller says that photos cannot prove, such as battery health |
| Before you buy | Checks to do in person, questions for the seller, negotiation tips and safety advice |

The AI only describes what it sees. Prices and verdicts come from fixed rules in the
app, so the AI cannot invent a price, and the same facts always give the same verdict.

```mermaid
flowchart LR
    L[Listing and photos] --> F[Cloud Function]
    F <--> G[Gemini]
    F --> O[Observations]
    L --> P[Price estimate]
    D[(Price data)] --> P
    O --> V[Verdict rules]
    P --> V
    L --> V
    V --> R[AI Deal Report]
```

### How the price range is estimated

The app looks for prices from the last 180 days for the same model, storage and PTA
status, in the same condition. If it finds fewer than three, it also accepts a condition
one step better or worse. Prices more than 40% away from the middle price are left out.
The range runs from the lowest to the highest price that remains. With fewer than three
prices, no range is shown.

### How the verdict is decided

The first rule that applies wins:

1. **Insufficient Information:** no photo shows the phone, or there is no price range.
2. **Not Recommended:** the condition is poor, a serious defect is mentioned, or the
   price is more than 15% above the range. A low price never cancels these.
3. **Must Buy:** good condition, a price in the lower half of the range, and no concerns.
4. **Can Buy:** everything else.

A price more than 30% below the range adds a caution. It does not accuse the seller.

## Built with

| Part | Technology |
| --- | --- |
| App | Flutter and Dart, with Provider for state |
| Accounts, database | Firebase Authentication and Firestore |
| Photos | Supabase Storage, through an Edge Function ([supabase/](supabase/README.md)) |
| Backend | Supabase Edge Functions in TypeScript; a Firebase Cloud Function for local use |
| AI | Google Gemini (`gemini-3.1-flash-lite`) |

## Run it

The project runs fully on your own computer with the free Firebase emulators. Only the
Gemini request goes over the internet.

1. Do the one-time setup under "Local use" in [functions/README.md](functions/README.md).
   You need Flutter, Node 22, Android Studio, the Firebase tools and a Gemini key.
2. In this folder, start the backend and leave its window open:

       .\local_backend.cmd

3. In a second window, start the app on an Android emulator:

       flutter pub get
       flutter run --dart-define=USE_EMULATORS=true

   If the build complains about the Android Gradle Plugin version, add
   `--android-skip-build-dependency-validation`.

No emails are sent this way. After signing up, open the verification link printed in the
backend window.

## Tests

    flutter test                             # the app
    npm --prefix functions test              # the backend
    npm --prefix functions run test:rules    # the database rules; needs the backend running

Results, including the test cases from the project proposal, are in
[docs/TEST_RESULTS.md](docs/TEST_RESULTS.md).

## Privacy and security

- Sellers are told, before posting, that an AI service may analyse their listing.
- The Gemini key stays on the backend. A test fails if it ever appears in the app.
- Contact details are removed from the text, as far as they can be recognised, and
  location data is removed from photos before anything is sent to Gemini.
- Only signed-in users can see listings, and only the seller can change one. Profiles and
  saved phones are private. See [firestore.rules](firestore.rules) and
  [storage.rules](storage.rules).
- Sellers' phone numbers are not in the listings. A buyer gets one by tapping Call or
  WhatsApp, for at most 20 sellers a day.
- Listing photos can be viewed by anyone who has the link. Location data is removed
  when they are uploaded.
- Each user can request 20 reports a day.

## Known limitations

- **The prices are samples.** `assets/price_data.json` holds 20 made-up records for
  testing, and every report says so. They must be replaced with real prices before the
  price check or verdict means anything.
- Orders and buy requests are not finished, so they are hidden in the app
  (`kOrdersEnabled` in `lib/core/constants.dart`).
- The AI can be wrong, and photos cannot show internal faults.

## Project structure

    lib/
      core/         theme, colours, constants, shared widgets
      models/       listing, user, AI analysis, price estimate
      services/     Firebase, the AI request, price estimate, verdict rules
      providers/    app state
      screens/      one folder per area: home, listing, report, saved, profile...
    assets/         logo, splash image, price data
    functions/      the backend that talks to Gemini
    test/           app tests

Screens never call Firebase directly. They use providers, which use the services
registered in `lib/services/service_registry.dart`.

## Team

| Member | Module |
| --- | --- |
| Nouman Ahmed (group leader) | App setup, authentication, AI analysis, Deal Report |
| Meerab Fatima | Seller listings, photos, AI image analysis |
| Muhammad Hassan Shahid | Marketplace, search and filters, price comparison |
| Syed Saim Abbas | Firebase data support, integration, testing |
