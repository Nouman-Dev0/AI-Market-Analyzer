# LocalLoot Cloud Functions

`analyzeListing` is a callable function. It takes `{ "listingId": "..." }` and
returns AI observations about that listing. It never returns a price or verdict.

```json
{
  "listingId": "...",
  "imageStatus": "analyzed | partial | unavailable",
  "imagesAnalyzed": 0,
  "visibleObservations": [],
  "possibleMismatches": [],
  "unverifiedClaims": [],
  "suggestedChecks": []
}
```

Each list has at most 8 items of at most 300 characters.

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

1. **Blaze plan.** Cloud Functions, Secret Manager and calls to Gemini do not
   work on the Spark plan. Set a budget alert, and a quota on the Gemini key.
2. **Firestore rules.** The rules are not in this repo. Check in the console that
   clients cannot read or write `aiUsage/{uid}`, or users can reset their own
   limit, and that only the seller can write a listing. The function uses the
   Admin SDK, which ignores rules.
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
`.emulator-data/` for next time. The local database has no security rules.

`npm test` runs the tests. They use fake Gemini answers and need no key.

## Photos: what is still missing

The app does not upload photos yet, so every analysis is currently text only and
says so with `imageStatus: "unavailable"`. `photoUrls` is written by the client,
so the function never reads or fetches it.

Photos are analysed once the app uploads them to the default Storage bucket at:

    listing_photos/{sellerId}/{listingId}/{fileName}

- JPEG or PNG, up to 4 MB each. The first 6 by file name are used, 12 MB in total.
- Delete the file when a photo is removed from the listing. The function analyses
  whatever is in the folder.
- Storage rules must let only the seller write there, for example:

      match /listing_photos/{sellerId}/{listingId}/{fileName} {
        allow read: if request.auth != null;
        allow delete: if request.auth.uid == sellerId;
        allow create, update: if request.auth.uid == sellerId
          && request.resource.size <= 4 * 1024 * 1024
          && request.resource.contentType in ['image/jpeg', 'image/png'];
      }

No change to the function is needed. GPS and other metadata is removed from
photos before they are sent to Gemini.

## Cost limits

20 analyses per user per UTC day (`src/quota.ts`), at most 5 instances
(`src/index.ts`). Turning on App Check for the app and then setting
`enforceAppCheck: true` would also block calls from outside the app.
