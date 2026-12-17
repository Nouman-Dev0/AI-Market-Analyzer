# Supabase

The live app uses three functions here. They all check the Firebase login themselves.

## Listing photos

The live app keeps listing photos in the public Supabase bucket `listing-photos`
(JPEG and PNG, 4 MB). The bucket has no policies, so the app cannot write to it. It calls
the `listing-photos` function, which:

- checks the Firebase login, and for uploads that the email is verified
- stores photos only in the seller's own folder, `{sellerId}/{listingId}/`
- removes location and other metadata, because the photos are public
- allows 12 files for one listing and 50 listings for one person

## AI reports

`analyze-listing` takes `{ "listingId": "..." }` and returns AI observations, never a
price or verdict. It reads the listing with the person's own login, so `firestore.rules`
apply. Only the fields in `listing.ts` are read, and contact details are removed before
anything is sent to Gemini.

Each person gets 20 reports a day (UTC), and everybody together 500. The limits are in
`migrations/`. A report that fails because Gemini could not be reached does not count.

`functions/` (Firebase) is the older version, still used by the local backend. Until it
is removed, make changes to the prompt or the allowed fields in both.

## Sellers' phone numbers

`seller-contact` keeps each person's number in a private table, because every signed-in
user can read the listings. A seller's app saves the number when they post or edit a phone
or change their profile. A buyer gets one number at a time, for a phone that is for sale,
with a verified email and for at most 20 different sellers a day (UTC).

## Deploy

From the `localloot` folder (Docker is not needed):

    npx.cmd supabase@3 login
    npx.cmd supabase@3 functions deploy --use-api --remote=ikkkwaacmyoklxzqpqhq

Before the first deploy, in the Supabase dashboard:

1. **SQL Editor:** run each file in `migrations/`, oldest first.
2. **Edge Functions > Secrets:** add `GEMINI_API_KEY`.

Supabase gives the function its secret key. Never put that key, or
the Gemini key, in the app or in git.

## Test

With [Deno](https://deno.com) installed, in each function's folder:

    deno test --no-lock

## Using another project

Change `kSupabaseUrl` in `lib/core/constants.dart` and the address in `firestore.rules`,
then deploy both the function and the rules.
