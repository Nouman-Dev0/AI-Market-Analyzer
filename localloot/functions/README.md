# LocalLoot Cloud Functions

`analyzeListing` is a callable function. It takes `{ "listingId": "..." }` and
returns AI observations about that listing. It never returns a price or verdict.

```json
{
  "listingId": "...",
  "imageStatus": "analyzed | partial | unavailable",
  "imagesAnalyzed": 0,
  "photosShowPhone": false,
  "visibleObservations": [],
  "possibleMismatches": [],
  "unverifiedClaims": [],
  "suggestedChecks": []
}
```

Each list has at most 8 items of at most 300 characters. `photosShowPhone` is false
when there are photos but none shows a phone. The verdict is decided in the app by
fixed rules (`lib/services/analyzer_service.dart`).

What it does, in order: checks sign-in and verified email, validates the id,
loads the listing (it must be active), counts the call against the user's daily
limit, loads photos, asks Gemini, validates the answer. Only the fields in
`src/listing.ts` are sent. Contact details, the seller's name and money amounts
are removed from free text first. This works by pattern, so an unusually written
phone number or address could still get through.

In the app: `ServiceRegistry.analysis.analyzeListing(listingId)`. Every error
carries `details.reason`, which `lib/services/gemini_service.dart` turns into an
`AiAnalysisException` with a sentence to show.

## Before the first deploy

1. **Blaze plan.** Storage, Cloud Functions, Secret Manager and calls to Gemini do not
   work on the Spark plan. Set a budget alert, and a quota on the Gemini key.
2. **Firestore rules**, in `firestore.rules`. Only signed-in users can read listings,
   only the seller can change one, profiles are private, and nobody can reset their
   own AI limit. This replaces whatever rules the project has now, and needs no paid
   plan:

       firebase deploy --only firestore:rules --project localloot-f9c4d

   After changing them, or a field in `Listing.toMap()`, run `npm run test:rules`
   while the local backend is running. The function uses the Admin SDK, which ignores
   rules.
3. **The Gemini key**, stored in Secret Manager:

       firebase functions:secrets:set GEMINI_API_KEY --project localloot-f9c4d

   Create a new key for this. Delete any key that was ever in the app, a `.env`
   file or a chat. The command asks for the value, so it stays out of your shell
   history.

   After changing the key, deploy again so the function picks it up.
4. Deploy:

       firebase deploy --only functions --project localloot-f9c4d

## Local use

Works on the free Spark plan: everything runs on your computer and nothing is
deployed. Gemini is still called for real, with your key.

Once: install Node 22, Android Studio (its Java is used) and the Firebase tools
(`npm install -g firebase-tools`), run `npm ci` in this folder, and create
`functions/.secret.local` (ignored by git) with one line:

    GEMINI_API_KEY=your-key

Each time, from `localloot/`:

1. Run `.\local_backend.cmd` and leave its window open.
2. Run `flutter run --dart-define=USE_EMULATORS=true` on the Android emulator.
   If the build complains about the Android Gradle Plugin version, add
   `--android-skip-build-dependency-validation`.

The local database starts empty, so sign up and create a listing first. No email
is sent: the verification link is printed in the backend window, and opening it
verifies the account. Stop the backend with Ctrl+C (answer N if Windows asks to
terminate the batch job) so that accounts and listings are saved in
`.emulator-data/` for next time. The local database uses `firestore.rules` too.

`npm test` runs the tests. They use fake Gemini answers and need no key.

## Photos

With the local backend, the app uploads photos to the Storage emulator
(`lib/services/emulator_photo_storage.dart`). The live app uses Supabase instead
(see `supabase/README.md`), which this function cannot read yet. The path is:

    listing_photos/{sellerId}/{listingId}/{fileName}

- JPEG or PNG, up to 4 MB each. The first 6 by file name are used, 12 MB in total.
- The function analyses whatever is in the folder, so the app deletes a file when
  its photo is removed from the listing. It never reads or fetches `photoUrls`,
  which is written by the client.
- `storage.rules` lets only the seller write there.

- Listings posted before uploads existed have no photos and are analysed as text
  only (`imageStatus: "unavailable"`).

GPS and other metadata is removed from photos before they are sent to Gemini.

## Cost limits

20 analyses per user per UTC day (`src/quota.ts`), at most 5 instances
(`src/index.ts`). Turning on App Check for the app and then setting
`enforceAppCheck: true` would also block calls from outside the app.
