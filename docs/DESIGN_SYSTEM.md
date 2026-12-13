# UTS SmartRoom visual system (Phase 8a)

## Palette
Material 3 uses ColorScheme.fromSeed with deep blue #1F4E79. White surfaces sit on #F6F8FB scaffolds; #E9EFF6 provides tonal emphasis. Text uses #163956 or secondary #536273 (both exceed 4.5:1 on these surfaces). Amber #805500 on #FFF0CE highlights pending items. Approved/resolved use #23633E, rejected #B3261E, cancelled #59616B, completed #455D70 and in-progress deep blue. StatusChip always includes a label and icon so colour is not the only signal.

## Typography and spacing
Use the platform font with no runtime font downloads. Screen titles are 22/600, section and card headings 16/600, body 14/400 and captions 12/400. Spacing tokens are 4, 8, 12, 16 and 24dp. Cards have 16dp corners, zero elevation and no outline; filled fields have 12dp corners. App bars use a surface background, explicit dark title colour, no tint and consistent left alignment.

## Components
Theme tokens live in lib/core/theme. Shared widgets live in lib/core/widgets: BookingCard, RoomCard, StatusChip, SectionHeader, InfoRow, EmptyState and ErrorState. BookingCard emphasizes the room and combined date/time; secondary icon rows show building and participants. Documents use a small chip, actions wrap below. List cards never display database IDs. Only booking details show an eight-character reference. RoomCard uses a 64dp image or tonal room-type thumbnail, capacity, up to three facility icons and distance. Existing notification UUIDs are hidden at presentation time; new notification text comes from RUN_009.sql.

## Screen patterns
Dashboard leads with the next booking, then a slim summary and two-column compact quick actions. Check-in/out and history remain linked below. Notifications and profile sit in the app bar; Logout is in profile. Pull to refresh retains the dashboard refresh action.

Browse Rooms places search above horizontally scrolling filter chips with sheets for selection; Nearest available retains the existing slot picker and location controls. GPS distances use a badge; fallback distances read “~178 m from campus centre” in secondary caption text.

Availability offers the next fourteen days plus the existing date picker. Free slots become selectable chips; busy and past slots are disabled and struck through. The safe-area bottom bar summarizes selection and continues to the existing booking form. Two columns accommodate larger text, three at normal size. Eligibility and database validation remain unchanged.

Profile uses normal-contrast read-only fields labelled Read only, one Edit action, and Logout below. Notification cards use readable text, an unread dot and relative minute/hour timestamps.

## Accessibility and verification
Interactive controls retain Material padded touch targets of at least 48dp. Flexible text, horizontal filter/day scrolling, wrapped actions and vertically scrolling bodies support 360dp screens at 1.3x text scale. Verify all screens using the existing design_system_test.dart suite; run flutter test and flutter analyze, excluding Material import deprecation infos when counting changed-file issues.

## Database deployment
Run supabase/RUN_009.sql manually in Supabase SQL Editor; do not run both copies. supabase/migrations/005_notification_copy.sql contains identical SQL for migration-based deployments. Dates in notification bodies use Asia/Kuala_Lumpur. This only replaces the existing trigger function and preserves status events, notification type, permissions and ownership. Existing stored notification text is not rewritten.

## Phase 8a verification and changed files
`flutter test`: 66 tests passed, including every screen at 360dp/1.3x text scale, filter-sheet interaction, slot selection and Continue navigation, readable booking dates, hidden legacy notification UUIDs and explicit AppBar title colour. `flutter analyze --no-pub`: zero changed-file issues after excluding Material import deprecation infos. No physical-phone visual verification was performed in this phase. SQL was prepared and compared between copies, not executed.

Changed files:
- lib/core/theme/app_theme.dart
- lib/core/theme/app_text_styles.dart
- lib/core/widgets/booking_card.dart
- lib/core/widgets/info_row.dart
- lib/core/widgets/room_card.dart
- lib/core/widgets/room_image.dart
- lib/core/widgets/empty_state.dart
- lib/core/widgets/notification_text.dart
- lib/features/booking/screens/booking_widgets.dart
- lib/features/booking/screens/booking_qr_screen.dart
- lib/features/booking/screens/room_availability_screen.dart
- lib/features/dashboard/screens/dashboard_screen.dart
- lib/features/rooms/screens/browse_rooms_screen.dart
- lib/features/notifications/screens/notifications_screen.dart
- lib/features/notifications/services/local_notification_coordinator.dart (display text only)
- lib/features/profile/screens/profile_screen.dart
- test/design_system_test.dart
- supabase/RUN_009.sql
- supabase/migrations/005_notification_copy.sql
- docs/DESIGN_SYSTEM.md


## Web Admin

The React admin interface uses the same primary blue (`#1F4E79`) as the mobile app. Its canonical tokens are `web_admin/src/styles/tokens.css`, imported once through `src/style.css`. The web specification uses background `#F7F9FB`, white cards, subtle fields/table headers `#F2F5F8` and tonal tracks `#EEF2F6`. Text is `#1B2430` with secondary `#5B6573`. The system font uses tabular numbers and weights 400/500/600; web titles are 28/36, section titles 20/28, body 14/20 and captions 12/16. Cards have 16px corners, modals 20px and controls 12px. Tone separates surfaces; table row hairlines and focus/error rings are the normal outlines.

`web_admin/src/components/Layout.tsx` owns the 240px sidebar, top bar, account menu and responsive navigation. At widths below 1024px the sidebar becomes a left drawer. Login uses the auth layout. Content is limited to 1040px, and tables scroll within cards rather than across the page.

`web_admin/src/components/ui/` contains Button, StatusChip, Card, PageHeader, DataTable, FilterBar, Drawer, Modal, ConfirmDialog, FormField, EmptyState, ErrorState, Skeleton, Toast and Toggle. PageState composes load/empty/failure states; ToastProvider persists action feedback across route changes. Use these components instead of duplicating markup and styles. The old `src/ui.tsx` compatibility barrel and DrawerHeader component have been removed.

Rooms use a three-column card grid and an edit Modal with existing/selected image previews. Facilities pair a table with the new/edit form. Reports open a Drawer with signed photo preview, preview Retry, status and resolution note. Users use labelled role selects and active Toggles, with ConfirmDialog before any write. Booking rows and drawers retain their document links, status timeline, note validation and Approve/Reject handlers. Human names are primary text; missing joins display readable fallbacks rather than UUIDs.

Every data page has shared loading, empty and retryable error states. Charts show their own empty messages, while Login shows a session skeleton and retryable authentication error. Existing mutations, explicit refresh/retry, document opening, export and authentication actions announce success/error using Toast; inline errors persist until corrected or retried. The overlay primitive traps Tab/Shift+Tab, restores the opener, locks background scrolling and supports Escape dismissal. Busy writes cannot be dismissed.

Active text must meet 4.5:1 contrast. The exact palette tokens remain available, but `--text-tertiary` on white is only 3.11:1 and `--accent` on white is only 2.01:1. Consequently references/placeholders/captions/ticks use secondary text and the pending KPI uses `--pending`; these are presentation substitutions for accessibility. All status text/background pairs meet 4.5:1 (minimum 4.99:1 for inactive/cancelled). Status icons and labels avoid color-only meaning. Inputs, buttons, links, table scroll regions, upload areas and disclosures expose visible 2px focus rings.

Verification covers 1280, 1200, 1100, 1024, 1023, 900, 800 and 768px, keyboard focus/trapping, confirmation cancellation, photo retry, form errors and both mutation outcomes. Browser checks intercept backend calls; they do not write live data. Required source checks are `npm run build` and `npm run typecheck` from `web_admin`. Reports/Users require the committed `supabase/migrations/007_admin_design_fields.sql`; applying that migration to a live database remains a separate deployment step.
