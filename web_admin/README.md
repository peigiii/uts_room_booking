# UTS SmartRoom Admin

React, TypeScript and Vite interface for reviewing bookings and managing rooms, facilities, users, room reports and timetable updates. The dashboard includes charts and CSV export.

The site uses the signed-in administrator's session and a Supabase publishable key. Database RLS enforces access. Maintenance-block editing, booking-rule editing and broadcast notifications are not included.

Hosted site: https://peigiii.github.io/uts_room_booking/

## Local setup

Use Node.js 20.19+ or 22.12+. From the repository root:

```powershell
cd web_admin
npm ci
Copy-Item .env.example .env
```

Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` in `.env`. These values are included in the browser build; never use a secret/service-role key here. The local `.env` file is ignored by Git.

```powershell
npm run dev
```

Open the local URL printed by Vite. The Supabase schema must already be installed. Create the first administrator using the SQL procedure in [Backend setup](../docs/BACKEND.md#how-to-run).

Reports and Users require `supabase/migrations/007_admin_design_fields.sql`, which adds report category/resolution fields and the admin-only email lookup. The Timetable page also requires the [automatic-sync backend](../docs/AUTOMATIC_TIMETABLE_SYNC.md).

## Build and deploy

```powershell
npm run typecheck
npm run build
```

For Vercel or Netlify, set the project root to `web_admin`, build command to `npm run build` and output directory to `dist`. Add both `VITE_` variables before building. `vercel.json` and `public/_redirects` provide the SPA routing fallback for their respective hosts. Add the hosted URL to Supabase Auth URL settings as needed.

## Components and styles

Theme variables are defined in `src/styles/tokens.css` and imported through `src/style.css`. The app bundles Plus Jakarta Sans and DM Serif Display. Shared controls and page states are exported from `src/components/ui/`; layout and responsive navigation are in `src/components/Layout.tsx`.

Reuse the existing form fields, tables, dialogs and toasts when adding a page. Keep field errors next to inputs, provide Retry for failed reads, and label status chips with text and an icon. Dialogs handle keyboard focus and restore it when closed. Busy writes prevent dismissal.

Dates are displayed in Asia/Kuala_Lumpur. Booking documents use 60-second signed URLs; report previews use one-hour signed URLs. Status notifications are created by database triggers, so the admin client does not insert a second notification.

## Dashboard calculations

Room utilisation uses approved and completed booking time over the last seven days, divided by active-room count multiplied by 24 hours and seven days. It measures the configured 24-hour capacity, not campus opening hours.

Building counts include pending, approved and completed bookings from the start of the current month through today. Requested and approved chart series are grouped by request date; the approved series also includes completed bookings.

## GitHub Pages build

Run `npm run build:pages` with the public Supabase settings in `.env`. This build uses `/uts_room_booking/` as its asset base and hash routing so refreshing a page works on GitHub Pages. Publish the contents of `dist/` to the `gh-pages` branch, with an empty `.nojekyll` file. The repository Pages source is that branch at its root. Keep the default `npm run build` for Vercel, Netlify or local previews.
