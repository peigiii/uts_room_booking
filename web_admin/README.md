# UTS Room Admin

React, Vite and TypeScript admin interface for the existing Supabase backend. It uses only the signed-in administrator's JWT and the public Supabase publishable key. Database RLS decides which actions are allowed.

## Local setup

Use Node.js 20.19+ or 22.12+.

```powershell
cd web_admin
npm install
Copy-Item .env.example .env
```

Edit `.env` with `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` from your Supabase project settings. The key is publishable and is exposed in the browser. Do not put a secret or service role key here. `.env` is gitignored.

```powershell
npm run dev
```

Open the local URL Vite prints. For production verification run `npm run build` and `npm run typecheck`.

The database schema and buckets must already be installed. To make the first admin, create a Supabase Auth account, then follow the manual SQL Editor profile promotion in [BACKEND.md](../docs/BACKEND.md#how-to-run). The admin site cannot create its first admin itself.

## Free deployment

Set the project root to `web_admin`, build command to `npm run build`, and output directory to `dist`. Add the same two `VITE_` environment variables in the hosting dashboard before building. Deploy on Vercel or Netlify's free plan. `vercel.json` handles direct navigation to React routes on Vercel; `public/_redirects` is copied into `dist` and provides the SPA fallback on Netlify. Add your deployed URL under Supabase Auth URL configuration if your Auth settings require it. No deployment is performed by this project.

## Scope

Includes bookings, rooms, facilities, room problem reports, dashboard charts and users. Includes dashboard CSV export. Maintenance blocks, booking rules editing and broadcast notifications are outside this version. Booking status notifications are created by the database trigger; the site does not insert duplicates. Private booking documents use 60-second signed URLs; report previews use one-hour signed URLs.

## Design system

### Tokens and layout

`src/styles/tokens.css` is imported exactly once, by `src/style.css`. It retains the supplied blue/amber palette, semantic surfaces, status pairs, radii and spacing. Use CSS variables rather than adding page-specific colors. Typography uses the system stack, tabular numbers and weights 400/500/600. Titles are 28/36, sections 20/28, body 14/20 and captions 12/16. Surfaces have no shadows; only menus/overlays and toasts may use elevation.

`src/components/Layout.tsx` wraps all pages. Its admin variant has the 240px sidebar, 64px top bar, breadcrumb and account menu with Logout. Below 1024px, navigation opens in a focus-trapped left drawer. The auth variant centers Login without admin navigation. Page content is at most 1040px wide; tables scroll inside their own rounded cards.

### Components

Import shared UI from `src/components/ui`. The directory exports Button, StatusChip, Card, PageHeader, DataTable, FilterBar, Drawer, Modal, ConfirmDialog, FormField, EmptyState, ErrorState, Skeleton, Toast and Toggle, plus the composed PageState and ToastProvider.

- Button provides primary/secondary/danger/ghost variants, a 32px small size and loading/disabled behavior. Inside forms, explicitly set `type="submit"` for save actions.
- DataTable takes typed columns and rows; use `title` for truncated cell content. Keep requester/room names as primary text and show only eight-character references. Missing names use readable fallbacks.
- FormField associates labels, helper text and errors with inputs or textareas. Native selects keep explicit accessible labels. Error messages remain next to the field even when a toast also announces the failure.
- Drawer, Modal and ConfirmDialog share the overlay primitive: Escape/backdrop dismissal, scroll locking, trapped Tab/Shift+Tab, and focus restoration. Busy mutations prevent dismissal. Users' role/activation changes are saved only after confirmation.
- PageState composes Skeleton, EmptyState and ErrorState. Supply Retry for load failures and specific empty copy/actions; filtered tables offer Clear filters. Dashboard charts have their own empty states. Login has a session skeleton and retryable authentication error; it has no data-list empty state.
- ToastProvider sits above the router so action feedback survives navigation. `useToast().notify(message)` announces success; `notify(message, 'error')` announces an error. `useErrorToast` connects existing page/action error strings. Success toasts last four seconds; error toasts last six. Inline errors and Retry remain available after the toast dismisses.

Room edits preserve the existing facilities/location fields under Room settings and preview selected images using temporary object URLs. Report photos use signed URLs and offer Retry when a preview fails. Booking documents retain the existing signed-link handler. Every displayed date uses Asia/Kuala_Lumpur and booking ranges use an en dash.

### Accessibility and validation

All active text and placeholders target at least 4.5:1 contrast. The supplied `--text-tertiary` and `--accent` tokens are retained, but are not readable text on white (3.11:1 and 2.01:1 respectively). References, placeholders, timeline captions and chart ticks use `--text-secondary`; the pending KPI uses `--pending` for a readable amber-brown foreground. All status pairs exceed 4.5:1; the lowest is inactive/cancelled at 4.99:1. Status chips include an icon and label.

Buttons, links, selects, inputs, scrollable tables, upload areas and disclosure controls have visible 2px keyboard focus rings. Disabled controls are excluded from the text-contrast requirement. Checks cover all six data pages at 1280, 1200, 1100, 1024, 1023, 900, 800 and 768px; tables must not widen the page. Browser checks use intercepted Supabase responses, including loading/empty/error states and successful/failed mutations, without changing live records.

Run the required checks from `web_admin`:

```powershell
npm run build
npm run typecheck
```

### Database prerequisites

Apply `supabase/migrations/007_admin_design_fields.sql` to the existing database before using Reports and Users. It adds report category/resolution fields and the admin-only `admin_profile_emails` RPC. The RPC checks active admin access and keeps emails out of the general profiles table. The migration is committed as source; no live database migration is applied by the UI work. Existing reports default to General.

Dashboard utilisation is booked time across active rooms divided by their total 24-hour availability over seven days. Building counts include pending, approved and completed bookings in the current month through today. Requested/approved chart series group bookings by request date; approved includes completed bookings.
