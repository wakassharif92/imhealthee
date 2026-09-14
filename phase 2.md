# Phase 2

## Habits module (replaces Routine Plan)

Full design, rationale and open questions are in `pending.md` under
"Habits module — replaces Routine Plan". Noted here because it overlaps with
the Book Reading module below: both would own a daily page target, and only
one should.


## Book Reading

Status: hidden from production More menu for now.

Planned module scope:
- Search books using Open Library.
- Allow custom book names when metadata is unavailable.
- Let users enter total pages manually.
- Set a daily page target.
- Store reminder preferences such as night reading, work-break reading, interval-based reading, morning reading, or random reading.
- Let users log pages read at any time.
- Show reading stats for selected date ranges:
  - Pages read
  - Books added
  - Books finished
  - Active books
  - Per-book progress

Implementation note:
- Initial code exists in the app but the production entry point is hidden.
- Supabase setup file exists at `supabase/book_reading_setup.sql`.
