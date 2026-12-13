# UTS SmartRoom: execution plan (all decisions already made)

Codex = executor. Do not redesign, rename, add features, or ask questions. Follow file names, class names, and signatures exactly. Visual values come from `UTS_SmartRoom_Codex_Spec.md`. Screenshots show layout only.
After each phase: run `flutter analyze`, fix all issues, reply with ONE line: `Phase N done` plus any deviation.

## Fixed decisions
- Dependencies: `go_router`, `google_fonts`, `qr_flutter`, `image_picker`, `file_picker`, `intl`. No other packages.
- State: one `AppStore extends ChangeNotifier` (singleton, `lib/state/app_store.dart`), consumed with `ListenableBuilder`. No Provider/Riverpod/Bloc.
- Demo clock: `AppClock.now` is fixed to `DateTime(2026, 11, 26, 13, 35)`. Never call `DateTime.now()` elsewhere.
- Icons: Material Icons only (`Icons.*`, rounded variants where available).
- Every color/size/radius from `lib/theme`. No literals elsewhere.

## Code quality rules (mandatory, checked at every phase)
**Write the smallest amount of code that matches the design. Nothing extra.**
1. No dead code: no unused imports, variables, parameters, methods, classes, files, assets, or dependencies. No commented-out code. No TODO/FIXME. No `print`. No placeholder text like "lorem".
2. No extra files. Create only the files listed in this plan. If something seems to need a new file, put it in the nearest listed file instead. No README, docs, scripts, or example files.
3. No extra features. Build only what the screenshots and notes show. No dark mode, localization, settings screens, onboarding, analytics, extra animations (only shimmer and normal ripples), or "nice to have" options.
4. No extra abstractions. No base classes, generic helpers, utility dumps, extension collections, repositories, services, dependency injection, code generation, or design patterns beyond what this plan names. Prefer a plain function or a plain widget.
5. No duplication. Any widget used on 2 or more screens lives in `lib/widgets`. Screens contain layout and wiring only. If you copy-paste a block, extract it.
6. Theme only. No literal colors, font sizes, radii, paddings, or magic numbers outside `lib/theme` (the only exceptions: list-item counts, flex values, and the 8-to-18 hour constants in `availability_ribbon.dart`). Read values from `AppColors`, `AppText`, `AppSpacing`, `AppRadii`.
7. Small files. Widget files <= 150 lines, screen files <= 250 lines. If a screen is longer, move repeated parts into `lib/widgets`, not into new files.
8. State discipline. Shared data lives in `AppStore`. `StatefulWidget` only for local UI state (selected slot, form fields, tab index). Dispose every controller. No `setState` for shared data.
9. Clean Dart. Use `const` wherever possible, named parameters, `final` by default, private (`_`) for anything used in one file only, no `dynamic`, no `!` unless a null is impossible, no nested ternaries, early returns instead of deep nesting.
10. Comments only for non-obvious logic, one line each. No banner comments, no commented explanations of obvious code.
11. Mock data contains only what this plan lists. No extra rooms, users, or bookings.
12. Tests: exactly two. `test/pick_time_logic_test.dart` (the rules in "Pick-time logic") and `test/widget_smoke_test.dart` (app builds and shows Login). No other tests.
13. Formatting: add `flutter_lints` and keep `analysis_options.yaml` default. `dart format .` and `dart fix --apply` must leave no changes. `flutter analyze` must report zero issues, zero warnings.

### Definition of done for every phase
- Only the phase's listed files were created or changed.
- Rules 1-13 above hold. Before replying, search the code for unused code and delete it.
- The screen matches the screenshot layout at 360x800 with no overflow.

## File tree (create exactly these)
```
lib/main.dart
lib/router.dart
lib/theme/{app_colors,app_text,app_spacing,app_radii,app_theme}.dart
lib/models/{room,booking,app_notification,problem_report,app_user}.dart
lib/mock/mock_data.dart
lib/state/{app_store,app_clock}.dart
lib/widgets/{buttons,status_chip,chips,time_slot_chip,date_chip,availability_ribbon,room_card,booking_card,app_text_field,app_search_bar,app_bottom_nav,app_top_bar,app_bottom_sheet,sticky_action_bar,banners,app_snack_bar,skeleton,empty_state,file_row,qr_frame,app_dialog,campus_illustration,status_timeline,facility_icon}.dart
lib/screens/gallery/gallery_screen.dart
lib/screens/{auth/login_screen,auth/register_screen,home/home_screen,rooms/rooms_screen,rooms/rooms_map_view,rooms/filter_sheet,rooms/room_details_screen,booking/pick_time_screen,booking/booking_form_screen,booking/submitted_screen,bookings/bookings_screen,bookings/booking_details_screen,notifications/notifications_screen,report/report_screen,report/my_reports_screen,profile/profile_screen,profile/edit_profile_screen,system/error_screen,system/location_off_screen}.dart
```

## Models
```dart
enum BookingStatus { pending, approved, checkedIn, completed, rejected, cancelled }
enum ReportStatus { open, inProgress, resolved }
enum Facility { projector, aircon, whiteboard, power, wifi }   // icons: videocam, ac_unit, draw, power, wifi
enum RoomType { meeting, lecture, lab, study }
class Room { String id,name,building; int level,capacity,walkMin; RoomType type; List<Facility> facilities; List<(int,int)> busy; } // busy = minute-of-day ranges, e.g. (480,600)
class Booking { String id,roomId,code,purpose; DateTime start,end; int participants; List<String> files; BookingStatus status; String? adminNote,reviewer; Map<String,DateTime> stamps; }
class AppNotification { String id,title; String body; DateTime time; bool read; BookingStatus kind; String? bookingId; }
class ProblemReport { String id,roomId,category,description; DateTime date; ReportStatus status; String? photoPath; }
class AppUser { String name,email,studentId,role; }  // role: Student | Lecturer
```
`stamps` keys: `submitted`, `approved`, `rejected`, `checkedIn`, `completed`.

## AppStore API (exact)
```dart
final user; List<Room> rooms; List<Booking> bookings; List<AppNotification> notifications; List<ProblemReport> reports;
RoomFilters filters;          // availableNow=true, types, buildings, facilities, minCapacity
List<Room> get filteredRooms;
int get unreadCount;
bool offline=false, locationOn=true, loading=false, failed=false;   // demo toggles
Booking addBooking(Room r, DateTime start, DateTime end, String purpose, int participants, List<String> files); // status pending
void cancel(String id); void undoCancel(); void checkIn(String id); void checkOut(String id);
void markAllRead(); void addReport(ProblemReport r); void login(String email,String pw) /* throws on bad input */;
```

## Mock data (put in mock_data.dart)
Rooms: Meeting Room 2.01 (Block A, L2, cap 12, walk 3, busy 08:00-10:00, 12:00-13:00 and 14:00-15:30, so it is free at the demo clock 13:35), Discussion Room B1.04 (Block B, L1, cap 6, walk 5), Lecture Hall LT3 (Block C, L1, cap 120, walk 7, busy until 16:00), Computer Lab C2.10 (Block C, L2, cap 40, walk 6), Library Study Room 5 (Library, L5, cap 8, walk 8). Give each remaining room a simple busy list so every availability badge in the design appears at least once.
Bookings (user Aisyah Nabila, UTS2023-04512, aisyah@students.uts.edu.my, Student): one Approved today 14:00-15:30 Meeting Room 2.01 (the Home next-booking); Pending Fri 27 Nov 09:00-10:30 Library Study Room 5; Approved Mon 30 Nov 11:00-12:00 Discussion Room B1.04; Rejected Tue 1 Dec 15:00-17:00 Computer Lab C2.10 (note "Room reserved for exam preparation. Please pick another slot.", reviewer "Mr. Hakim"); Completed Wed 25 Nov; Cancelled Mon 23 Nov; one CheckedIn variant created when user taps Check in. Codes like `SR-240826-0142`.
Notifications: 4 items matching the spec (2 unread). Reports: 3 items (Open, In progress, Resolved).

## Widget signatures (exact)
```dart
PrimaryButton({required String label, VoidCallback? onPressed, bool loading=false, IconData? icon, double height=52})
TonalButton(same) ; AppTextButton({required String label, VoidCallback? onPressed, Color? color})
StatusChip.booking(BookingStatus s) ; StatusChip.report(ReportStatus s)
AppFilterChip({label, selected, onTap, IconData? icon}) ; AppChoiceChip(same)
TimeSlotChip({required String label, required SlotState state, VoidCallback? onTap, bool joinLeft=false, bool joinRight=false}) // SlotState {free,busy,selected}
DateChip({required DateTime date, bool selected, bool isToday, bool hasAvailability, VoidCallback? onTap})
AvailabilityRibbon({required List<(int,int)> busy, (int,int)? selected, int? nowMinute, RibbonSize size=RibbonSize.mini, ValueChanged<int>? onTapMinute}) // 480..1080
RoomCard({required Room room, required RoomAvailability availability, VoidCallback? onTap}) // availability: freeNow | freeAt(HH:mm) | busyUntil(HH:mm)
BookingCard({required Booking booking, required Room room, required BookingCardActions actions})
AppTextField({label, hint, helper, errorText, controller, maxLines=1, obscure=false, enabled=true, suffix})
AppSearchBar({hint, onChanged, onTap}) ; AppBottomNav({required int index, required ValueChanged<int> onTap})
AppTopBar({required String title, String? subtitle, int unread=0, VoidCallback? onBell})
showAppBottomSheet(BuildContext, WidgetBuilder) ; StickyActionBar({required Widget child})
OfflineBanner() ; showAppSnack(BuildContext, String msg, {String? actionLabel, VoidCallback? onAction})
SkeletonBox({double? width, required double height, double radius=12})
EmptyState({required String title, String? body, String? actionLabel, VoidCallback? onAction})
FileRow({required String name, required String size, FileRowState state, double? progress, String? error, VoidCallback? onRemove})
QrFrame({required String code}) ; showAppDialog(BuildContext,{title,body,cancelLabel,confirmLabel,bool destructive=false})
CampusIllustration({double width=176}) ; StatusTimeline({required Booking booking})
```

## Routes (go_router)
`/login`, `/register`, ShellRoute with bottom nav: `/home`, `/rooms`, `/bookings`, `/profile`. Full-screen: `/rooms/:id`, `/rooms/:id/time`, `/rooms/:id/book` (extra: start,end), `/submitted/:bookingId`, `/bookings/:id`, `/notifications`, `/report`, `/reports`, `/profile/edit`, `/error`, `/location-off`, `/gallery`. Initial: `/login`.

## Pick-time logic (exact)
Slots = 20 half-hour slots, 08:00-18:00; slot i covers `480+30i` to `510+30i` minutes. Selection state `(startIdx, endIdx)`:
- no selection + tap free slot → start=end=i
- start set, end == start, tap j>i → end=j; if any busy slot in i..j → reset to start=j; else keep
- anything else → restart at tapped slot
- length (end-start+1) > 6 slots → keep selection, show error "Maximum 3 hours per booking", Continue disabled
- busy slots never tappable; past slots on today are busy
Summary text: `ddd d MMM · HH:mm–HH:mm · N hrs` (N = length/2, show "1.5 hrs" for halves). Date strip = today + 13 days; booking limit 30 days is only a rule text.

## Phases
**P0 (Luna low)**: create project, pubspec deps, folder tree with empty files. Reply with tree.
**P1 (Terra medium)**: `lib/theme/*`, all `lib/widgets/*`, `gallery_screen.dart` showing every widget and every state. No real screens. Images: 4 design-system boards.
**P2 (Luna medium)**: models, mock, `app_store`, `app_clock`, `router.dart`, `main.dart`, shell + bottom nav, `home_screen.dart` (3 states via `store.loading` and empty bookings). Images: Home group.
**P3 (Luna medium)**: `rooms_screen`, `filter_sheet`, `rooms_map_view` (CustomPaint), `room_details_screen`. Filters really filter. Images: Rooms group.
**P4 (Terra medium)**: `pick_time_screen`, `booking_form_screen`, `submitted_screen` with the exact pick-time logic above and form validation (purpose required, participants 1..capacity, max 3 files, 20 MB, pdf/doc/docx). Images: Book-a-room group.
**P5 (Luna medium)**: `bookings_screen`, `booking_details_screen`, status timeline, QR, cancel dialog, Undo snackbar, check in/out (window: `start-10min` to `end`). Images: Bookings + Booking details groups.
**P6 (Luna low)**: notifications, report, my reports, profile, edit profile, logout dialog. Images: last group.
**P7 (Luna low)**: login, register, error, location-off, global offline banner, debug demo toggles on `/gallery` (offline, loading, failed, locationOff). Images: system-states group.
**P8 (Terra medium)**: cleanup audit. (a) Delete every unused import, variable, parameter, method, class, file, and dependency. (b) Replace any literal visual value outside `lib/theme` with a theme constant. (c) Merge duplicated widgets into `lib/widgets`. (d) Split any file over its line limit by moving repeated parts into `lib/widgets`. (e) No overflow at 360x800 and 411x891. (f) Amber appears at most once per screen. (g) Touch targets >= 48. (h) Only the two allowed tests exist. (i) `dart format .`, `dart fix --apply`, `flutter analyze`, `flutter test` all clean. Reply with a list of what you deleted or merged.

## Standard prompt for each phase (copy, fill N and file names)
```
Phase N. Read UTS_SmartRoom_Execution_Plan.md and UTS_SmartRoom_Codex_Spec.md. Implement ONLY the files listed for Phase N, with the exact names and signatures given. Attached images show layout. Do not add features, files, or abstractions beyond the plan, rename anything, or ask questions. Follow the Code quality rules. If something is missing, make the smallest reasonable choice and mention it in one line. Run flutter analyze and fix all issues. Reply: "Phase N done" plus deviations.
```
