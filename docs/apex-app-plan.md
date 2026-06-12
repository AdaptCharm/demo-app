# AM-Skjema — Digital Arbeidsmiljømålingsskjema

Build plan for an Oracle APEX application that replaces the handwritten A4
"Arbeidsmiljømålingsskjema" (work environment measurement form) with a
mobile-first tablet app. Field operators register samples through a guided
wizard, the lab enters filter weights later, and all calculations
(extracted volume, dust concentration) happen automatically in the database.

---

## 1. Goals and scope

**Today:** 20–30 paper sheets per day. Each sheet holds up to 6 samples plus
2 field blanks. Values are written by pen, calculations are done by hand
(and occasionally wrong — column AM 20-2 on the reference sheet computes to
5.0 mg/m³, not the handwritten 4.8), and the sheets must be archived and
re-typed for any reporting.

**Target:**

1. Tablet-friendly APEX app (installable as a PWA, works in landscape and portrait).
2. Dashboard as the home screen; one tap to start a new measurement session.
3. A wizard that mirrors how the work actually happens in the field.
4. Automatic numbering, automatic calculations, validation at entry time.
5. A second workflow for the lab (filter weights arrive hours/days after sampling).
6. Reporting, export, and trend analysis on top of clean structured data.

**Key insight from the paper form:** filling the sheet is a *two-phase*
process. In the field you record positions, pump flow at start/stop, and
sampling time. The filter weights (`Filter eksponert/ueksponert`) and the
resulting concentration are filled in *later*, after lab weighing. The app
must model this as a status workflow, not a single form.

---

## 2. Architecture

```
┌─────────────────────────────────────────────────────────┐
│ Tablet / Desktop browser                                │
│   Oracle APEX app (Universal Theme, PWA-enabled)        │
│   - Mobile-first pages, touch targets, wizard           │
└──────────────────────────┬──────────────────────────────┘
                           │ HTTPS
┌──────────────────────────┴──────────────────────────────┐
│ ORDS (Oracle REST Data Services)                        │
└──────────────────────────┬──────────────────────────────┘
┌──────────────────────────┴──────────────────────────────┐
│ Oracle Database                                         │
│   Schema AM_APP                                         │
│   - Tables (sessions, samples, lookups)                 │
│   - Virtual columns for calculations                    │
│   - PL/SQL package AM_PKG (business logic, numbering)   │
│   - Views for reporting                                 │
└─────────────────────────────────────────────────────────┘
```

Principles:

- **Logic in the database, not in page processes.** All calculations and
  the sample-number generator live in one PL/SQL package (`AM_PKG`) and in
  virtual columns. Pages stay thin; logic is testable and reusable
  (e.g. for a future REST API or bulk import).
- **Status-driven workflow.** A session moves through a defined lifecycle;
  what users can edit depends on status + role.
- **Lookups instead of free text** wherever the paper form repeats values
  (locations, measurement positions, employees) — this is what makes
  reporting possible later.
- **Universal Theme, no custom CSS framework.** Use APEX's built-in
  responsive grid, Cards regions, and Touch-optimized components. Enable
  the built-in PWA option so the app installs on the tablet home screen.
- **Roles:** `FIELD` (operators), `LAB` (weighing), `SUPERVISOR`
  (approve/report), `ADMIN` (lookups, users). Start with APEX
  authentication; swap to SSO/LDAP later without app changes.

---

## 3. Database design

```mermaid
erDiagram
    AM_LOCATIONS ||--o{ AM_SESSIONS : "has"
    AM_LOCATIONS ||--o{ AM_POSITIONS : "suggests"
    AM_SESSIONS  ||--o{ AM_SAMPLES : "contains"
    AM_EMPLOYEES ||--o{ AM_SAMPLES : "carried by"

    AM_LOCATIONS {
        number   id PK
        varchar2 name "e.g. Anodemontasje AP18, Badlageret"
        varchar2 is_active
    }
    AM_POSITIONS {
        number   id PK
        number   location_id FK
        varchar2 name "e.g. Ved hoved, Ved soer"
        varchar2 is_active
    }
    AM_EMPLOYEES {
        number   id PK
        varchar2 employee_no UK
        varchar2 display_name
        varchar2 is_active
    }
    AM_SESSIONS {
        number   id PK
        varchar2 session_no UK "e.g. AM 20"
        date     session_date
        number   location_id FK
        varchar2 status "DRAFT|SAMPLING|AWAITING_LAB|COMPLETED|APPROVED"
        varchar2 is_trial "Under forsoek flag"
        varchar2 notes
        varchar2 created_by
        date     created_at
    }
    AM_SAMPLES {
        number   id PK
        number   session_id FK
        varchar2 sample_no UK "AM 20-1 ... / AM 20 BLIND 1"
        varchar2 sample_kind "REGULAR|BLIND"
        varchar2 position_name "Navn column"
        number   employee_id FK "nullable"
        varchar2 place_vehicle "Sted/Kjoeretoey"
        date     start_at "Start kl."
        date     stop_at "Stopp kl."
        number   flow_start_lpm
        number   flow_stop_lpm
        number   sampling_min "default: stop-start, overridable"
        number   filter_exposed_mg "lab"
        number   filter_unexposed_mg "lab"
        number   f_dust_mgm3 "lab"
        number   f_gas_mgm3 "lab"
        varchar2 comments
        number   volume_m3 "VIRTUAL"
        number   dust_conc_mgm3 "VIRTUAL"
    }
```

Calculated columns (Oracle virtual columns, verified against the paper sheet):

```sql
volume_m3       AS ( ROUND( (flow_start_lpm + flow_stop_lpm) / 2
                            * sampling_min / 1000, 3) ),
dust_conc_mgm3  AS ( ROUND( (filter_exposed_mg - filter_unexposed_mg)
                            / NULLIF( (flow_start_lpm + flow_stop_lpm) / 2
                                      * sampling_min / 1000, 0), 1) )
```

Sample numbering: each session gets a running number (`AM 20`); samples are
`AM 20-1 … AM 20-n`, blanks are `AM 20 BLIND 1/2` — generated by
`AM_PKG.next_sample_no(session_id, kind)`, never typed by hand.

Every table gets the standard audit columns (`created`, `created_by`,
`updated`, `updated_by`) maintained by a trigger or APEX's built-in support.
Blind samples carry the same weight columns; they are used for QC and can
later drive optional blank-correction of concentrations (decide with the
lab in iteration 3).

### Status lifecycle

```mermaid
stateDiagram-v2
    [*] --> DRAFT : wizard started
    DRAFT --> SAMPLING : header saved, pumps running
    SAMPLING --> AWAITING_LAB : all samples stopped,\nfilters sent to lab
    AWAITING_LAB --> COMPLETED : lab enters filter weights
    COMPLETED --> APPROVED : supervisor sign-off
    APPROVED --> [*]
    SAMPLING --> DRAFT : reopen (FIELD)
    COMPLETED --> AWAITING_LAB : reopen (LAB)
```

Edit rules: `FIELD` edits in DRAFT/SAMPLING, `LAB` edits weights in
AWAITING_LAB, nobody edits APPROVED (admin can reopen with an audit note).

---

## 4. User flows

### Field operator (the main flow — replaces the paper sheet)

```mermaid
flowchart TD
    A[Open app on tablet] --> B[Dashboard]
    B -->|Tap 'Ny måling'| C[Wizard step 1:\nDate, location, trial-flag]
    C --> D[Wizard step 2:\nAdd samples one by one]
    D --> E[Sample modal:\nposition, employee, place/vehicle,\nflow start, start time = now]
    E -->|Add another| D
    D --> F[Wizard step 3:\nReview list + add blinds]
    F -->|Save| G[Session status = SAMPLING]
    G --> H[...hours later...]
    H --> I[Dashboard: 'Pågående målinger' card]
    I --> J[Open session, tap sample,\n'Stopp' modal: flow stop, stop time = now]
    J -->|All stopped| K[Tap 'Send til lab'\nstatus = AWAITING_LAB]
```

### Lab technician

```mermaid
flowchart TD
    A[Dashboard] --> B[Lab worklist:\nsessions AWAITING_LAB]
    B --> C[Open session]
    C --> D[Weight-entry grid:\nexposed / unexposed mg per sample,\nincl. blinds]
    D --> E[Concentrations auto-calculated\nand shown immediately]
    E --> F[Mark session COMPLETED]
```

### Supervisor

Dashboard KPIs → completed sessions → review concentrations vs. limits →
approve → export (Excel / PDF that mirrors the paper layout for archiving).

---

## 5. Page structure

```mermaid
flowchart TD
    P9100[9100 Login]
    P1[1 Dashboard]
    P9100 --> P1

    P1 --> W[100–120 Wizard: Ny måling]
    W --> W1[100 Step 1: Header]
    W --> W2[110 Step 2: Samples]
    W --> W3[120 Step 3: Review and submit]

    P1 --> P200[200 Målinger - session list,\nfaceted search and report]
    P200 --> P210[210 Session detail -\nsamples as cards on mobile]

    P1 --> P300[300 Lab worklist]
    P300 --> P310[310 Lab weight entry]

    P1 --> P400[400 Rapporter and trender]
    P1 --> P500[500-530 Admin]

    M1([Modal 111: Add/edit sample])
    M2([Modal 112: Stop sample])
    M3([Modal 113: Add blind])
    M4([Modal 211: Confirm delete/reopen])
    M5([Modal 311: Edit single weight])
    W2 -.-> M1
    P210 -.-> M1 & M2 & M4
    W3 -.-> M3
    P310 -.-> M5
```

| Page | Type | Purpose |
|---|---|---|
| 1 Dashboard | Cards + badges | "Ny måling" action button; cards for *Pågående* (SAMPLING), *Venter på lab*, *Fullført i dag*; small KPI charts. Role-aware: lab users see the lab queue first. |
| 100–120 Wizard | 3-step wizard | Step 1 header (date defaults to today, location from LOV, trial switch). Step 2 sample list with big "Legg til prøve" button. Step 3 review, add blinds, submit. |
| 111 Sample modal | Modal drawer | Position (LOV per location + free text), employee (LOV), place/vehicle, flow start (numeric pad), "Start nå" button stamps the time. |
| 112 Stop modal | Modal drawer | Flow stop + "Stopp nå"; shows computed sampling time; warns if flow drifted > 5 %. |
| 200/210 Sessions | Faceted report / master-detail | Browse, filter by date/location/status; detail shows samples as cards (mobile) or grid (desktop). |
| 300/310 Lab | Worklist + editable grid | Tablet/desktop weight entry; live calculated concentration column; blinds included. |
| 400 Reports | Charts + IR | Concentration trends per location/position, export to Excel; printable PDF replica of the A4 form for the archive. |
| 500–530 Admin | Simple IG pages | Locations, positions, employees, users/roles. |

UX rules applied throughout: numeric fields open the numeric keypad
(`inputmode="decimal"`), time stamps are one-tap buttons (never typed),
required-now vs. fill-later fields are visually distinct, and nothing on a
field-phase page asks for lab-phase data.

---

## 6. Validations (server-side, in `AM_PKG`)

- Flow values within plausible range (e.g. 0.5–5.0 l/min); warn (not block) if |start − stop| > 5 %.
- `stop_at > start_at`; sampling time auto-derived, manual override logged.
- Exposed weight ≥ unexposed weight (else warn — possible swapped filters).
- Cannot submit to lab with unstopped samples; cannot complete with missing weights.
- Concentration shown against configurable limit values with color badges (future: per-substance limits table).

---

## 7. Iteration plan

Each iteration ends with something deployed and usable. Don't start the
next one until real users have touched the previous one.

### Iteration 1 — Data model + plain CRUD (1 week)
Schema, virtual columns, `AM_PKG` numbering, audit columns. One faceted
report + standard form pages over sessions/samples (APEX "Create
Application" wizard output, lightly cleaned). Admin pages for locations/
positions/employees. **Goal: prove the model holds real data — type in
yesterday's paper sheets and check the calculated columns match.**

### Iteration 2 — Mobile field wizard (1–2 weeks) ← the actual win
Dashboard v1 (action button + session cards), the 3-step wizard, sample
add/stop modals, "Start/Stopp nå" stamping, status DRAFT→SAMPLING→
AWAITING_LAB. PWA enabled, tested on the actual tablet in the actual hall.
**Goal: one team stops using paper for the field phase.**

### Iteration 3 — Lab workflow + full lifecycle (1 week)
Lab worklist, weight-entry grid, auto concentrations, COMPLETED/APPROVED,
role-based edit locks, validations from §6, decision on blank correction.
**Goal: paper is fully retired for the pilot team.**

### Iteration 4 — Reporting & rollout (1 week)
Dashboard KPIs, trend charts, Excel export, printable A4-replica PDF for
the archive, faceted search polish. Onboard remaining teams; bulk-import
historical sheets if wanted.

### Iteration 5 — Hardening (ongoing)
SSO integration, limit-value tables and alerting, optional blank
correction, REST endpoint for the lab's instruments (auto-import weights
from the balance instead of typing), offline strategy if connectivity in
the hall proves unreliable (APEX PWA + local queue, or pre-create sessions
where coverage exists).

---

## 8. Why this order

- Iteration 1 first because every later screen sits on the model; changing
  the model after the wizard exists is 3× the work.
- The wizard (iteration 2) before lab entry because the field phase is the
  time-consuming, error-prone, 20–30-sheets-a-day pain — the lab can keep
  writing two numbers on paper for one more week.
- Reporting last because it is only as good as the data quality the first
  three iterations enforce — and it needs a few weeks of real data to be
  meaningful anyway.
