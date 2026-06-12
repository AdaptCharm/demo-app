# Pages 500/510/520 — Admin: Steder, Posisjoner, Ansatte

| | |
|---|---|
| **Iteration** | 1 |
| **Page type** | Interactive Grid (editable), one page per lookup |
| **Authorization** | Administration Rights |
| **Navigation** | Menu *Admin* (children: Steder, Posisjoner, Ansatte) |

Plain maintenance pages for the lookup tables. Desktop-oriented (admins use
a PC); no mobile variants needed. All three follow the same recipe.

## Common recipe

1. **Create Page → Interactive Grid**
2. Editing Enabled: **On**
3. Remove audit columns from the grid (`CREATED*`, `UPDATED*`)
4. `IS_ACTIVE`: Switch column (`Y`/`N`), default `Y`
5. **Deactivate, don't delete**: rows referenced by samples/sessions can't
   be deleted (FK). Grid → *Edit* → **Allowed Row Operations**: Add and
   Update only (no delete). Retiring a value = set *Aktiv* off; it then
   disappears from the LOVs but history keeps its name.

## Page 500 — Steder

| | |
|---|---|
| Page Number / Name | `500` / `Steder` |
| Source | Table `AM_LOCATIONS` |
| Columns | `NAME` (label `Sted`, required), `IS_ACTIVE` (label `Aktiv`) |

## Page 510 — Posisjoner

| | |
|---|---|
| Page Number / Name | `510` / `Posisjoner` |
| Source | Table `AM_POSITIONS` |
| Columns | `LOCATION_ID` (Select List, LOV `LOV_LOCATIONS`, required, label `Sted`), `NAME` (label `Posisjon`, required), `IS_ACTIVE` |

These are the suggestions behind the "Navn" field when registering samples
(e.g. *Ved hoved*, *Ved sør*). Operators can still type new ones in the
field; review this list now and then and absorb the good ones.

## Page 520 — Ansatte

| | |
|---|---|
| Page Number / Name | `520` / `Ansatte` |
| Source | Table `AM_EMPLOYEES` |
| Columns | `EMPLOYEE_NO` (label `Ansattnummer`, required), `DISPLAY_NAME` (label `Navn`, required), `IS_ACTIVE` |

> Future (iteration 5): replace manual maintenance with a sync from the HR
> system via REST. The table layout already supports it (`EMPLOYEE_NO` is
> the natural key).

## Test checklist

- [ ] Seed data visible: 1 sted, 6 posisjoner, 3 ansatte.
- [ ] Adding a new position under *Anodemontasje AP18* makes it appear in
      the position LOV on page 210.
- [ ] Setting an employee inactive removes them from `LOV_EMPLOYEES` but
      samples already linked still show their name.
- [ ] Pages are hidden from users without admin rights.
