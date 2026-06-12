# Page 210 — Målingsdetaljer (header + samples + workflow buttons)

| | |
|---|---|
| **Iteration** | 1 |
| **Page type** | Blank page, two regions |
| **Source** | `V_AM_SESSIONS` (header), `AM_SAMPLES` (grid) |
| **Authorization** | Must Not Be Public |
| **Opened from** | Page 200 card tap |

The whole paper sheet on one page: header on top, one row per sample below,
and the status workflow as buttons. In iteration 1 sample editing happens in
an Interactive Grid (desk work — typing in existing paper sheets); the
touch-friendly add/stop modals replace it for field use in iteration 2.

## 1. Create the page

**Create Page → Blank Page**, Page Number `210`, Name `Målingsdetaljer`.
Page Items to create: `P210_ID` (Hidden), `P210_STATUS` (Hidden).

## 2. Region: *Måling* (header)

| Attribute | Value |
|---|---|
| Type | Form |
| Source | `V_AM_SESSIONS`, Where Clause `id = :P210_ID` — or table `AM_SESSIONS` with Form Initialization on `P210_ID` |
| Items | Display Only: `P210_SESSION_NO` (label `Måling`), `P210_SESSION_DATE` (`Dato`), `P210_LOCATION_NAME` (`Sted`), `P210_STATUS_LABEL` (`Status`), `P210_IS_TRIAL` (`Under forsøk`, shown as Ja/Nei) |

Simplest: make the region **Form on `V_AM_SESSIONS`**, every item
*Display Only*, no DML process — all changes go through page 201 or the
workflow buttons. Add a *Form Initialization* process (PK `P210_ID`).
Also map `STATUS` into hidden `P210_STATUS` — the buttons' conditions use it.

Edit button: `REDIGER` (region button) → redirects to page **201**, item
`P201_ID = &P210_ID.`. Server-side Condition: Item `P210_STATUS` is in
`DRAFT,SAMPLING` (Type: *Value of Item in List*).

## 3. Region: *Prøver* (Interactive Grid)

| Attribute | Value |
|---|---|
| Type | Interactive Grid, **Editable** |
| Source SQL | see below |
| Edit enabled when | Add/Edit/Delete authorized via the grid's *Allowed Row Operations Column* `ROW_OPS` (see SQL) |

```sql
select id, session_id, sample_kind, sample_no, position_name, employee_id,
       place_vehicle, start_at, stop_at, flow_start_lpm, flow_stop_lpm,
       sampling_min, volume_m3, filter_exposed_mg, filter_unexposed_mg,
       dust_conc_mgm3, f_dust_mgm3, f_gas_mgm3, comments,
       case when :P210_STATUS in ('DRAFT','SAMPLING','AWAITING_LAB')
            then 'UD' end as row_ops
  from am_samples
 where session_id = :P210_ID
```
Page Items to Submit: `P210_ID, P210_STATUS`.

Column setup:

| Column | Settings |
|---|---|
| `SESSION_ID` | Hidden; Default Type **Item** = `P210_ID` (new rows attach to this session) |
| `SAMPLE_KIND` | Select List, LOV `LOV_SAMPLE_KIND`, default `REGULAR` |
| `SAMPLE_NO` | Display Only — **never typed**; the trigger numbers new rows on save |
| `POSITION_NAME` | Popup LOV `LOV_POSITIONS`, *Parent Item* — none here (no page-level location item), so instead set Cascading LOV Parent to a hidden `P210_LOCATION_ID` you also map in the header form; **Manual Entry: On** |
| `EMPLOYEE_ID` | Select List, LOV `LOV_EMPLOYEES`, Display Null: On |
| `START_AT`, `STOP_AT` | Date Picker, format `DD.MM.YYYY HH24:MI` |
| `FLOW_START_LPM`, `FLOW_STOP_LPM` | Number, Virtual Keyboard Decimal, format `990D00` |
| `SAMPLING_MIN` | Number (auto-set by `am_pkg.stop_sample` in iteration 2; editable here for transcription work) |
| `VOLUME_M3`, `DUST_CONC_MGM3` | **Display Only** (virtual columns — Query Only: On) |
| `FILTER_EXPOSED_MG`, `FILTER_UNEXPOSED_MG`, `F_DUST_MGM3`, `F_GAS_MGM3` | Number, Decimal keyboard |
| Audit columns | remove from grid |

Grid validations (Validations tab, per column):

1. `Stopp må være etter start` — PL/SQL Expression
   `:STOP_AT is null or :START_AT is null or :STOP_AT > :START_AT`
2. `Eksponert filter bør veie mest` — PL/SQL Expression
   `:FILTER_EXPOSED_MG is null or :FILTER_UNEXPOSED_MG is null or
   :FILTER_EXPOSED_MG >= :FILTER_UNEXPOSED_MG`
   (the DB also guards flow range and stop>start via check constraints).

## 4. Region: *Arbeidsflyt* (workflow buttons)

Static Content region, position *Page Header* or under the header form.
Five buttons; each has **Server-side Condition** on `P210_STATUS`
(*Value of Item in List*), a confirmation dialog
(Behavior → *Execute Server-side Code* process, see below), and
*Database Action: none* (processes do the work).

| Button | Visible when status | Process code (Processing tab, one per button, Server-side Condition = button pressed) |
|---|---|---|
| `START` "Start prøvetaking" (Hot) | `DRAFT` | `am_pkg.start_sampling(:P210_ID);` |
| `TIL_LAB` "Send til lab" (Hot) | `SAMPLING` | `am_pkg.submit_to_lab(:P210_ID);` |
| `FULLFOR` "Fullfør" (Hot) | `AWAITING_LAB` | `am_pkg.complete_session(:P210_ID);` |
| `GODKJENN` "Godkjenn" (Hot) | `COMPLETED` | `am_pkg.approve_session(:P210_ID);` *(authorization `is_supervisor`)* |
| `GJENAPNE` "Gjenåpne" | `SAMPLING,AWAITING_LAB,COMPLETED,APPROVED` | `am_pkg.reopen_session(:P210_ID);` |

Each button: Action **Submit Page**, *Warn on Unsaved Changes: Do Not Check*
off (keep the check so grid edits aren't lost), and on the button set
**Confirmation message** (Behavior → Confirm) e.g. *"Send målingen til
lab? Prøvene kan ikke lenger endres av felt."*
After processing add one Branch back to page 210 (`P210_ID` preserved).
`AM_PKG` raises clear Norwegian error messages (e.g. unstopped samples) —
APEX shows them as error notifications automatically.

## 5. Test checklist (uses the seeded sheet AM 20)

- [ ] Open AM 20: header shows *Fullført*, grid shows 8 rows, with
      `VOLUME_M3`/`DUST_CONC_MGM3` filled and read-only
      (AM 20-4 → 0.878 / 45.2).
- [ ] Grid is read-only (no add/delete) because status is COMPLETED.
- [ ] *Godkjenn* moves it to *Godkjent*; *Gjenåpne* moves it back.
- [ ] Create a fresh session via 200→201, add two grid rows **without**
      typing sample numbers → saved as `AM 21-1`, `AM 21-2`.
- [ ] *Send til lab* on a session with an unstopped sample is rejected with
      the package's error message.
