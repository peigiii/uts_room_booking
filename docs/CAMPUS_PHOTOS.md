# Room and campus photos

## Images used by the app

Room cards, details and map previews use a shared image resolver. Administrator-uploaded room images take priority over bundled assets. Room details show one image; the earlier campus gallery and thumbnails are no longer displayed.

| Bundled file | Room mapping |
| --- | --- |
| `LTA.jpg`, `LTB.jpg`, `LTC.jpg` | Lecture Theatre A, B and C respectively |
| `discussionroomlibrary.jpg` | ARC discussion rooms; the room number is unidentified |
| `computerlab.png` | Computer-lab names or types |
| `class.jpg` | R-prefixed rooms and CLASS/CLASSROOM types |
| `hibiscushall.jpg` | Hibiscus Hall |

These files were supplied by the team and are bundled under `assets/rooms/`. Computer-lab and hall mappings take priority over the general classroom mapping. Shared type photos do not identify every individual room's interior. The app has no runtime dependency on the original local files.

## Campus source photos

Five resized WebP photographs were obtained on 13 December 2026 from the university's Centre for International Relations:

- [Campus courtyard, walkway and study area](https://cir-uts.my/)
- [Lecture theatre photographs](https://cir-uts.my/campus-facilities/)

Exact source URLs and SHA-256 hashes are in `CAMPUS_PHOTOS.json`. The photographs remain university material; no open licence is claimed. They could not be matched to individual bookable room IDs and must not be presented as verified room interiors. The facilities page also repeats theatre photographs under the ARC heading, so those images were not used to identify ARC rooms.

Font licences are stored separately with the font assets.
