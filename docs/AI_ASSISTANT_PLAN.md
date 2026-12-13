# Room assistant implementation plan

Scope: text conversation in Chinese/English, date/time/people/facilities, follow-up corrections, live available-room results, and prefilled booking confirmation. Reuse the existing BLoC/repository architecture and database booking constraints.

Cost constraint: no billing activation, payment method, paid deployment, model upgrades, or automatic paid fallback. Cloud AI stays disabled until the owner verifies a Gemini Free project with no billing account. Keys belong only in Edge Function secrets. A basic local parser and editable search form remain usable without a model.

## Implementation sequence

1. Define a strict request model, Malaysia time conversion, local parsing and input validation.
2. Add conversation state, real availability lookup and capacity/facility matching.
3. Add a themed assistant screen, editable conditions, room cards and home/rooms entry points.
4. Add an authenticated Supabase Edge Function for bounded Gemini structured extraction, with configuration and rate-limit failures handled explicitly.
5. Prefill the existing booking form; retain manual confirmation, pending approval and database conflict handling.
6. Run Dart analysis, unit/widget tests, backend tests and Android build. Document deployment, zero-billing checks and demo cases.

## Verification requirements

- Missing or ambiguous fields never trigger guessed bookings.
- Malaysia calendar dates are independent of device timezone.
- Date/time, positive attendance and current booking rules are validated.
- Maintenance/bookings are excluded using the existing availability RPC, not cached snapshots.
- A changed request immediately removes obsolete recommendations.
- Reset/navigation cannot publish late asynchronous results.
- AI timeout/quota/missing configuration falls back transparently; it never invokes a different paid service.
- Search never creates a booking. Confirmation uses the existing authenticated booking repository.
- No provider keys, billing credentials, private booking records or student identifiers in source or APK.

## Delivery status

Code implementation is complete. Flutter analysis, 102 Flutter tests, 12 backend tests and Deno type checking passed. Both basic-mode and cloud-ready release APK compilations passed. The final cloud-ready APK is delivered at `output/assistant/UTS-SmartRoom-assistant.apk`; it transparently uses basic mode until the hosted function and free-provider secrets are configured.

Hosted deployment was completed through the owner's Edge session after explicit approval to store the existing Gemini key in Supabase Secrets. Both Gemini and Supabase displayed Free plans. `room-assistant` was successfully deployed and both `GEMINI_API_KEY` and `GEMINI_FREE_TIER_CONFIRMED` were verified in the saved secrets list. No billing account or new provider key was created.

An unauthenticated hosted-function test returned HTTP 401 with `AUTH_REQUIRED`, confirming that the deployed handler rejects requests without a valid app login. The hosted legacy-JWT gateway setting remains enabled; the function also validates the user through Auth and checks the active profile. A successful signed-in app request to Gemini has not yet been verified. Controlled provider responses in automated tests are explicitly separate from a live AI check. Final validation requires the owner to sign into the delivered APK and send a request; do not claim live Gemini success until the app shows AI mode and returns valid results.
