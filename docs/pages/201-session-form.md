# Page 201 — Måling (header form, modal drawer)

| | |
|---|---|
| **Iteration** | 1 |
| **Page type** | Form (Modal Drawer) |
| **Source** | Table `AM_SESSIONS` |
| **Authorization** | Must Not Be Public |
| **Opened from** | Page 200 (*Ny måling*) and page 210 (*Rediger*) |

Create/edit the sheet header: date, location, "under forsøk", notes.
In iteration 2 the field crew gets the wizard instead; this form remains as
the supervisor's direct-edit tool.

## 1. Create the page

1. **Create Page → Form**
2. Page Number `201`, Name `Måling`, Page Mode **Modal Drawer**
3. Data Source: Table `AM_SESSIONS`
4. Primary Key: `ID`

## 2. Items

| Item | Type | Settings |
|---|---|---|
| `P201_ID` | Hidden | Primary key |
| `P201_SESSION_DATE` | Date Picker | Label `Dato`, Required, Default `trunc(sysdate)` (Type: Expression), Format `DD.MM.YYYY` |
| `P201_LOCATION_ID` | Select List | Label `Sted`, LOV `LOV_LOCATIONS`, Required, Display Null Value: On (`- Velg sted -`) |
| `P201_IS_TRIAL` | Switch | Label `Under forsøk`, On/Off values `Y`/`N`, Default `N` |
| `P201_NOTES` | Textarea | Label `Notater`, 3 rows |

Delete the wizard-generated items for `SESSION_SEQ`, `STATUS`, audit
columns — `SESSION_SEQ` comes from the trigger, `STATUS` is only changed via
`AM_PKG` (workflow buttons on page 210).

> The wizard maps every column into the form's *Form Region*; for the
> deleted items nothing more is needed — unmapped columns are simply left
> untouched by the DML process.

## 3. Buttons & processes

Standard wizard output is correct: `CANCEL`, `DELETE`, `SAVE`, `CREATE` +
*Form Initialization* + *Automatic Row Processing (DML)*.

Adjustments:

| What | Change |
|---|---|
| `DELETE` button | Server-side Condition: SQL Expression `:P201_ID is not null and exists (select 1 from am_sessions where id = :P201_ID and status = 'DRAFT')` — only drafts are deletable; later statuses are reopened instead. |
| Dialog Close DA | Make sure page 200/210 refresh on dialog close (wizard adds this when created from the 200 link; add a *Dialog Closed → Refresh* dynamic action on the calling pages if missing). |

## 4. Test checklist

- [ ] *Ny måling* on page 200 opens the drawer with today's date prefilled.
- [ ] Saving creates a session that appears on page 200 with badge *Utkast*
      and an auto-assigned number (`AM 21` — continues after the seed sheet).
- [ ] *Slett* is visible on a draft, hidden on the seeded `AM 20`
      (status COMPLETED).
