# UI styles and components

## Flutter app

The mobile theme is defined in `lib/core/theme/`. It uses dark text and primary controls, white surfaces, warm grey backgrounds and lavender highlights. Pending items use lavender, approved items use green, rejected items use red, and cancelled items use grey. The exact values are in `app_colors.dart`.

Plus Jakarta Sans is used for interface text and DM Serif Display for selected display headings. Both fonts are bundled, so rendering does not require a font download. Text styles are in `app_text_styles.dart`; spacing, control heights and corner radii are in `app_spacing.dart`.

Shared widgets in `lib/core/widgets/` include BookingCard, RoomCard, StatusChip, InfoRow, EmptyState and ErrorState. Use these widgets for consistent loading, empty and failure states. Room images keep a fixed footprint while loading and fall back to an icon when unavailable.

Booking cards show the room, date, time and status. Full database IDs stay out of list cards; booking details use a short reference. The dashboard prioritises bookings that need check-out or check-in, followed by upcoming approved bookings and pending requests.

Room queries keep time and attendee conditions together. Selected conditions pass through details and availability into the booking form. Location denial uses the campus-centre fallback without preventing a room search.

## Web Admin

Web theme variables are in `web_admin/src/styles/tokens.css`, imported through `src/style.css`. The web app uses the same bundled fonts and status palette as the mobile app. Layout and responsive navigation are in `src/components/Layout.tsx`.

Shared controls are in `src/components/ui/`. PageState handles loading, empty and error states; ToastProvider keeps action feedback available across route changes. Rooms use cards and an edit dialog. Reports use a drawer with photo preview, status and resolution note. User-role and activation changes require confirmation.

## Accessibility and checks

Keep labels and icons alongside status colours. Provide visible keyboard focus, field-level errors and Retry actions. Dialogs must trap keyboard focus, support Escape when idle and restore focus when closed. Test mobile layouts with enlarged text and check that web tables scroll inside their containers.

`test/design_system_test.dart` and `test/product_workflow_test.dart` cover mobile layout and interaction regressions. Run `flutter analyze` and `flutter test` from the root. For the admin app, run `npm run typecheck` and `npm run build` from `web_admin`, then check responsive layouts and keyboard navigation in a browser.
