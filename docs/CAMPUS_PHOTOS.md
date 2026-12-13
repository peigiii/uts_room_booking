# UTS campus photos

Added 13 December 2026 from the university's Centre for International Relations:

- https://cir-uts.my/ (campus courtyard, walkway, study area)
- https://cir-uts.my/campus-facilities/ (lecture theatres)

The exact source URLs and SHA-256 hashes are recorded in `CAMPUS_PHOTOS.json`. Five photographs are bundled as resized WebP assets (about 725 KiB altogether), so the reference gallery works offline without requests to the university server. The source photographs remain university material; no open licence is claimed.

No published photo could be confidently matched to an individual bookable room ID. Consequently, these images are displayed as **campus reference photos**, with a visible note that the selected room's interior has not been verified. They are not written into `rooms.image_url`, building records, capacity, or facilities. Existing administrator-uploaded room images take priority.

The facilities page repeats theatre photographs under the ARC heading. Those images have deliberately not been labelled as ARC/discussion-room interiors. The separate study-area photograph is labelled only as a UTS study area. The gallery's source button opens the relevant original institutional page.

Room cards use the courtyard as a fallback labelled “Campus view”. Room details show the gallery directly beneath the room heading. Existing room photos remain first, and booking actions and availability queries retain their existing code paths. No database, timetable, booking, or scheduler changes are needed for this feature. The new photos require an updated app build.

Validation: `flutter analyze --no-fatal-infos` reported no issues; all 207 Flutter tests passed. The selected-day regression also switches a gallery thumbnail and confirms the booking action remains present. Capture-mode tests explicitly wait for photo decoding before rendering screenshots, and the rendered room list and details were visually checked. Captures are in `output/campus-photos/`.

User-supplied photos from Downloads/image: LTA.jpg, LTB.jpg and LTC.jpg map to their exact room names (also Lecture Theatre A/B/C). discussionroomlibrary.jpg is used only for ARC discussion rooms and explicitly labelled as a reference with unidentified room number. Originals are bundled unchanged under assets/rooms; administrator image URLs retain priority. No booking or database records were modified.

Additional bundled user files: computerlab.png is shared by computer labs (name or type); class.jpg by R-prefixed rooms and CLASS/CLASSROOM types; hibiscushall.jpg maps to Hibiscus Hall. Hall and computer-lab rules take precedence over classroom type. Shared type images are labelled as reference photos. Room cards, details and map previews use the same resolver. Files are copied unchanged into assets/rooms, with no runtime dependency on Downloads.

UI simplified at user request: room details now show a single configured or bundled room photo. Campus gallery, thumbnails, photo captions, reference explanations, source links and card photo labels have been removed. Unmatched rooms do not show a campus photo in details. Prior gallery descriptions above document superseded behavior.
