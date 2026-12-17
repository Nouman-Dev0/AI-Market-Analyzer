# Test results

Last run: 17 December 2026, Flutter 3.50.3, Windows 11.

| Suite | Passed | Failed |
| --- | --- | --- |
| App | 118 | 0 |
| Backend | 17 | 0 |
| Database rules | 13 | 0 |
| Supabase functions | 19 | 0 |

The README explains how to run them.

## Test cases from the project proposal

| Test case | Expected behaviour | Result in the automated tests | Pass |
| --- | --- | --- | --- |
| Good condition and competitive price | Positive verdict with supporting reasons | Must Buy, with reasons | Yes |
| Overpriced listing | Price concern based on comparable data | Not Recommended: "well above the estimated range" | Yes |
| Photo contradicts description | Flag possible mismatch | Mismatch flagged; the verdict is never Must Buy | Yes |
| Missing photos or prices | Request more evidence; no forced verdict | Insufficient Information; the buyer is told to ask for photos | Yes |
| Suspiciously low price | Caution and safe next steps, not an accusation | Caution, with advice to ask why, meet in public and test first | Yes |
| AI or API failure | Clear error or retry; never a made-up report | Plain error message with "Try again"; no report or verdict is shown | Yes |

The proposal also lists a missing phone model. The sell form does not accept a listing
without one.

These tests use fixed inputs: example AI answers and a price range of Rs. 40,000 to
Rs. 50,000. They show that the rules work, not how accurate Gemini is.

## Checked by hand on an Android emulator

| Check | Result |
| --- | --- |
| Deal Report for a Redmi 12 listing at Rs. 15,000, using the real Gemini service | The photos did not show a phone. The report flagged the mismatch, cautioned about the low price and gave Insufficient Information |
| "Before you buy" checklist | All four parts shown |
| Saved, My Listings, Profile and product screens | Open correctly, with no order buttons |
| App icon, launch screen, splash screen and login | The logo is shown on each |

## Not tested yet

- A listing with real phone photos.
- Must Buy, Can Buy and Not Recommended on a real listing. Only automated tests cover them.
- Price estimates with real prices. The current price data is made up.
- How well users understand the report, which the proposal lists as a measure.
- A physical phone, and the deployed (online) backend.
