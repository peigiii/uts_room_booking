# Diagram notation and scope

The reservation, room-catalogue and timetable views use Crow’s Foot notation.
Double bar means exactly one; circle/bar means zero or one; circle/foot means zero or many.
An identifying relationship uses a solid line when the FK belongs to the child primary key.
Other FK relationships use dashed lines. PK, FK and UK mark keys; selected attributes are shown.
Rooms and profiles repeated across views represent the same SQL tables.
All FKs in the published migrations are shown; configuration tables and sync history have no invented links.
The auth-user/profile relationship is at most one at schema level; the signup trigger creates a profile.
At most three documents per booking is enforced by database logic, not a Crow’s Foot end symbol.

Architecture A is a C4 system-context diagram. Architecture B is a layered mobile component view,
kept separate from the context abstraction. The backend platform groups its managed services.
Project Edge Functions belong to UTS SmartRoom and run on Supabase.
Basic-mode APKs do not invoke Gemini. The public timetable worker is deployed on the backend.

Sources: supabase/migrations/*.sql, lib/main.dart, lib/data/cache/, lib/data/repositories/,
lib/features/, web_admin/src/db.ts and supabase/functions/.

Notation references:
- https://www.drawio.com/docs/tutorials/crows-foot-notation/
- https://c4model.com/diagrams/system-context
- https://c4model.com/diagrams/notation
- https://supabase.com/docs/guides/getting-started/architecture
