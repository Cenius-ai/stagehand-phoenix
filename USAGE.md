# USAGE.md — a walkthrough of Stagehand

Sign in with the demo stage management account at <http://localhost:4000>:

```
cenius@cenius.ai / cenius
```

Cast accounts (`nadia@stagehand.dev` / `stagehand`) sign in to the same screen
and land on their own call sheet instead.

## 1. Dashboard

`/dashboard` adapts to the role you signed in with.

- **Stage management** gets four headline numbers (productions, props tracked,
  cues written, upcoming calls), the next rehearsals across every production with
  a link straight to each call sheet, the production list, prop status counts and
  the cue sheets that are ready to run.
- **Cast** gets their next call as a card (call time, rehearsal block, venue,
  location, notes), the full list of their upcoming calls, and the productions
  they are on with their role and character.

## 2. Productions

`/productions` lists every show with its venue, dates and status. The sticky bar
under the header filters by status (with live counts) and searches title,
playwright and venue; the filters live in the URL, so a refresh keeps your view.

- **Create** — “New production” opens its own screen
  (`/productions/new`): title, playwright, venue, status, opening and closing
  nights, and notes. Dates are validated: the closing night cannot precede the
  opening night.
- **Open** a production to reach its workspace (`/productions/:id`): prop status,
  cue sheet list, cast, next rehearsals and the production record. Every section
  links into its own screen.
- **Edit / Archive / Delete** sit in the workspace header. Deleting asks for
  confirmation and removes everything scoped to that show.

## 3. Props

`/productions/:id/props` is the inventory: a dense table of prop, category,
status, location and quantity, with status counts above it (lines, items held,
checked out, needs attention).

- **Add prop** (`/productions/:id/props/new`) records name, category, status,
  location, quantity (1–999) and notes. The new prop appears in the list
  immediately and survives a reload.
- **Search and filter** by name or location and by status; both live in the URL.
  Filters compose — a search with no match shows a filtered empty state with a
  “Clear filters” action.
- **Check out / Return** switches a prop's status in one click; the status pill
  and the counts update without a page reload.
- **Open** a prop for its full record, or **Edit** it. Damaged and lost props can
  be flagged from the detail screen.

## 4. Cue sheets

`/productions/:id/cue-sheets` lists one card per sheet (scenes, cues, position)
with a button straight into run mode.

The editor (`/cue-sheets/:id`) is where the paperwork happens:

- Add a scene with its number and title.
- Add cues to a scene: cue number, type (lighting or sound), description and
  standby text. The type must be one of the two — anything else is rejected with
  a message at the field.
- Edit or delete a scene or a single cue inline; edits are saved immediately and
  the running order updates.
- The header shows scene, lighting, sound and total cue counts and links to
  run mode.

## 5. Live GO run mode

`/cue-sheets/:id/run` is the operator's screen.

- It starts **standing by** on the first cue: the big display shows what is
  coming, the “Next” block shows the cue after it, and the cue list on the right
  highlights the current cue and dims the ones already fired.
- **GO** advances one cue. **Back** steps back. The keyboard works anywhere on
  the page: <kbd>Space</kbd> or <kbd>Enter</kbd> fires GO, <kbd>←</kbd> steps
  back. A debounce stops one double event (keydown plus click) from firing two
  cues.
- The run timer starts on the first GO.
- **End run** shows the summary: cue sheet, production, cues fired, the final
  cue, elapsed run time and the operator. **Run again** resets the sheet.

Nothing is sent to hardware — Stagehand writes no show reports, exactly as
scoped.

## 6. Rehearsals and call times

`/productions/:id/rehearsals` lists the schedule (date, block, location, how many
people are called). “Schedule rehearsal” asks for a date, a start and end time
and a location; an end time that is not after the start time is rejected at the
field.

Each rehearsal opens its call sheet (`/rehearsals/:id/call-times`):

- A table of who is called when, sorted by call time, with each person's role and
  character.
- “Set a call time” lists the roster members who do not have one yet — the form
  defaults to the first of those and to the rehearsal's start time.
- Call times can be edited or removed; a second call time for the same person in
  the same rehearsal is rejected with a message.
- “Not called yet” keeps a visible list of the people still to be given a time.
- The rehearsal block itself can be edited inline, or deleted (with its call
  times).

## 7. Cast roster

`/productions/:id/cast` is who is on the show: add a person with a production
role (Actor, Understudy, Stage Manager, Lighting Operator, …) and an optional
character. Adding the same person twice is rejected. Removing someone takes them
off the call-sheet options.

## 8. My calls (cast view)

`/my/calls` shows the signed-in person's own upcoming calls only — call time,
rehearsal block, production, location, role and notes, with their next call
called out at the top. The page states plainly that Stagehand sends no emails or
texts: if something changes, contact the stage manager.
