# Phase 0 Audit — UTS Room Booking

## 1. Folder structure

```text
uts_room_booking/
├── android/
│   ├── app/
│   │   ├── google-services.json
│   │   ├── build.gradle.kts
│   │   └── src/main/AndroidManifest.xml
│   └── build.gradle.kts
├── ios/
├── lib/
│   ├── core/theme/
│   ├── data/models/room_model.dart
│   ├── features/
│   │   ├── authentication/screens/ (login, register)
│   │   ├── booking/screens/ (availability, booking, bookings, history, QR, check-in/out)
│   │   ├── dashboard/screens/
│   │   ├── notifications/screens/ and services/
│   │   ├── profile/screens/
│   │   ├── reports/screens/
│   │   └── rooms/screens/ (browse, details)
│   ├── firebase_options.dart
│   └── main.dart
├── linux/
├── macos/
├── test/
├── web/                 # Flutter platform shell; no separate Web Admin app found
├── windows/
├── firebase.json
├── pubspec.yaml
└── pubspec.lock
```

No `repositories/`, BLoC/provider/view-model layer, or separate Web Admin source directory appears in the project tree.

**Audit scope:** Read-only inspection of `lib/`, `pubspec.yaml`, and relevant Android configuration. No build, test, or runtime verification was performed.

## 2. State management

Feature screens are primarily `StatefulWidget`s and update with `setState`. There is no BLoC, Provider, or MVVM implementation. Screens load and persist data themselves; for example, the dashboard reads `SharedPreferences` and refreshes its own state.

## 3. Where data is stored now

- **Firebase setup:** `lib/main.dart` initializes Firebase from `lib/firebase_options.dart`; root `firebase.json`, `android/app/google-services.json`, and the Google Services Gradle plugin are present. `firebase_core`, `firebase_auth`, and `cloud_firestore` are dependencies. In the inspected feature flows, login/register do not call Firebase Auth, and no Firestore/Storage API use was found. No Firebase Storage package is listed.
- **SharedPreferences local JSON:** booking data uses `uts_smartroom_bookings` in booking, dashboard, history, QR, and check-in/out screens; notifications use `uts_smartroom_notifications` in `features/notifications/services/notification_service.dart`; reports use `uts_room_problem_reports` in `features/reports/screens/report_room_problem_screen.dart`. Profile fields are stored as `profile_name`, `profile_email`, `profile_id`, `profile_department`, and `profile_role` in `features/profile/screens/profile_screen.dart`.
- **Local document files:** `features/booking/screens/room_booking_screen.dart` copies selected supporting documents into the app documents directory and stores booking data locally. Those device paths need attention during backend migration.
- **Sample data:** `data/models/room_model.dart` contains six hard-coded `sampleRooms`; no room API/repository was found.

## 4. Models and fields

`RoomModel` in `lib/data/models/room_model.dart` has `id: String`, `name: String`, `building: String`, `type: String`, `capacity: int`, `facilities: List<String>`, and `isAvailable: bool`. Other persisted booking, report, and notification records are dynamic maps rather than typed models.

## 5. Screens

- Authentication: `LoginScreen`, `RegisterScreen`
- Dashboard: `DashboardScreen`
- Rooms: `BrowseRoomsScreen`, `RoomDetailsScreen`
- Booking: `RoomAvailabilityScreen`, `RoomBookingScreen`, `MyBookingsScreen`, `BookingHistoryScreen`, `BookingQrScreen`, `CheckInOutScreen`
- Notifications: `NotificationsScreen`
- Profile: `ProfileScreen`
- Reports: `ReportRoomProblemScreen`

## 6. Packages in `pubspec.yaml`

Runtime: `flutter` (SDK), `cupertino_icons`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `shared_preferences`, `qr_flutter`, `file_picker`, `path_provider`, `open_filex`.

Development: `flutter_test` (SDK), `flutter_lints`.

## 7. Debug or temporary code

- `features/booking/screens/my_bookings_screen.dart` has a debug-only “Debug: Approve Test Booking” control and `_approveTestBooking`, explicitly described in code as not a real administrator approval function; it is gated by `kDebugMode`.
- `features/authentication/screens/login_screen.dart` validates then navigates to the dashboard; a code comment says real authentication will be implemented later.
- `features/authentication/screens/register_screen.dart` only validates and shows a message that account creation will be connected later.
- The room catalogue is sample data in `data/models/room_model.dart`.
- Android release configuration currently signs with the debug signing config (`android/app/build.gradle.kts`).

## 8. Gaps against the six essential features

| Feature | Finding |
|---|---|
| 1. Secure authentication | **Missing.** No login/registration API, authenticated session, or token management in the inspected flows. Firebase initialization/dependencies do not implement these. |
| 2. MVVM/BLoC reactive dashboard | **Missing.** Dashboard uses `setState` and local preferences; no API-driven dashboard or MVVM/BLoC layer. |
| 3. GPS/map/nearest facility | **Missing.** No location or map packages/code were found. Android main manifest has no location permission declarations. |
| 4. Camera/gallery uploads and validation | **Partial.** Booking documents support PDF/DOC/DOCX selection and size/count validation with `file_picker`; the room-report form stores text only. No camera/gallery image picker was found. |
| 5. Offline caching | **Partial.** `SharedPreferences` does persist bookings, reports, notifications, profile data, and sample rooms locally, so local persistence exists. No network source, connectivity detection, or cache synchronization/conflict handling was found. |
| 6. Asynchronous notifications | **Partial.** Notification records are created and stored locally, and screens use SnackBars for action feedback. No push or OS local-notification integration or backend event stream was found. If the rubric accepts SnackBars alone as “toast,” that narrow part may count; asynchronous server alerts remain absent. |

Additional brief deliverables: no REST API integration or online/offline handling was found; no separate Web Admin implementation appears in the tree. The Flutter `web/` directory is only a platform shell, not evidence of an admin panel. An installable APK was not built or verified; current release signing uses the debug key.

## 9. Risks for migrating Firebase/local data to Supabase

- **Identity and ownership:** current profile fields are loose local values and bookings/reports are local JSON, not tied to a verified Supabase user ID. Define user matching, ownership, and recovery before applying RLS; otherwise records could be orphaned or attributed to the wrong account.
- **Local-only data migration:** SharedPreferences is on each device and offers no central export or server history. Decide whether to migrate existing device data, start clean, or provide a one-time import. The project cannot centrally discover existing users’ local records.
- **File storage transition:** booking attachments are copied to an app-private documents directory and referenced by local paths. These paths are not Supabase Storage objects; uploads, metadata updates, access policies, and behavior after app reinstall need a deliberate transition.
- **Data shape and validation:** only rooms have a typed model; other records use maps. Supabase tables need explicit columns/types, status mapping, date/time and timezone rules, ID strategy, constraints, and conversion/error handling. Booking overlap prevention must be enforced server-side to handle concurrent clients.
- **Firebase teardown sequencing:** Firebase is initialized at startup and Android applies Google Services configuration. Remove Firebase packages/config/plugin only after Supabase initialization and authentication are in place, or app startup/build can break. The current Firebase Auth/Firestore dependencies are not evidence of existing cloud data; confirm actual Firebase project contents separately if migration data matters.
- **Credentials and policies:** there is no Supabase configuration package or environment setup yet. Add only the public anon/publishable key to the client; keep service-role credentials out of mobile/web bundles. Design and verify RLS and Storage policies before connecting user data.
- **Android/platform readiness:** location and camera features will need permission flows and platform setup. The Android package ID is still `com.example.uts_room_booking` and release signing is debug-based; these affect deployment and should be resolved for a distributable APK.
- **Web Admin separation:** no admin app exists in the current tree. The planned React app will need its own authentication/role checks and must use the same Supabase schema and policies without exposing privileged keys.
- **Offline consistency and notifications:** after adding a backend, define conflict/retry behavior between local records and Supabase. Realtime-driven notifications also need user-scoped subscriptions and a policy for reconnects/duplicates; none of that is implemented yet.
