# 00 — Application setup (do this once, before any page)

Everything in this guide lives under **Shared Components** or the
application definition. All page guides assume these steps are done.

## 1. Create the application

1. **App Builder → Create → New Application**
2. Name: `AM-Skjema` · Appearance: leave **Universal Theme** defaults
   (Navigation: *Side Menu*; it collapses to a hamburger on tablets/phones).
3. Features: check **Install Progressive Web App** and **Access Control**.
   Leave the rest unchecked.
4. **Create Application**. Delete any sample pages it generated except
   Home (page 1) and Login (page 9999).

## 2. Application definition

**App xxx → Edit Application Definition:**

| Tab | Setting | Value |
|---|---|---|
| Definition | Application Alias | `AM-SKJEMA` |
| Properties | Friendly URLs | On |
| Progressive Web App | Enable / Installable | On / On |
| Progressive Web App | Display | `Standalone` (full-screen app feel on the tablet) |
| Globalization | Application Primary Language | `Norwegian Bokmål (nb)` |
| Globalization | Date Format | `DD.MM.YYYY` |
| Globalization | Timestamp/Time Format | `DD.MM.YYYY HH24:MI` |

## 3. Access control (roles)

The *Access Control* feature created pages 9xxx for user administration and
the roles `Administrator`, `Contributor`, `Reader`. Add our domain roles:

1. **Shared Components → Application Access Control → Add Role**, create:
   * `FIELD` — Operatør (feltregistrering)
   * `LAB` — Lab (veiing)
   * `SUPERVISOR` — Måleansvarlig (godkjenning, rapporter)
2. For each role, **Add Authorization Scheme** of type *Is in Role or Group*
   with the matching role. Name them `is_field`, `is_lab`, `is_supervisor`.
   Keep the generated `Administration Rights` scheme for `ADMIN` pages.
3. Add yourself as a user with all roles
   (**Application Access Control → Users**).

While building, you can set every page's authorization to
`Must Not Be Public` and tighten per page later — the per-page guides state
the intended scheme in their header.

## 4. Shared Lists of Values

**Shared Components → Lists of Values → Create (From Scratch, Dynamic):**

### `LOV_LOCATIONS`
```sql
select name as display_value, id as return_value
  from am_locations
 where is_active = 'Y'
 order by name
```

### `LOV_POSITIONS` (cascading; parent item is set per page)
```sql
select name as display_value, name as return_value
  from am_positions
 where is_active = 'Y'
   and location_id = :PARENT_LOCATION_ID
 order by name
```
> Returns the **name**, not the id — `am_samples.position_name` is free text
> with suggestions, exactly like the paper form. On each page that uses it,
> set *Parent Item(s)* to that page's location item (the guides say which),
> and on the page item set **Manual Entry: On** so new positions can be typed.

### `LOV_EMPLOYEES`
```sql
select display_name || ' (' || employee_no || ')' as display_value,
       id as return_value
  from am_employees
 where is_active = 'Y'
 order by display_name
```

### `LOV_STATUS` (Static)
| Display | Return |
|---|---|
| Utkast | `DRAFT` |
| Pågår | `SAMPLING` |
| Venter på lab | `AWAITING_LAB` |
| Fullført | `COMPLETED` |
| Godkjent | `APPROVED` |

### `LOV_SAMPLE_KIND` (Static)
| Display | Return |
|---|---|
| Prøve | `REGULAR` |
| Blindprøve | `BLIND` |

## 5. Navigation Menu

**Shared Components → Navigation Menu → Desktop Navigation Menu.** Entries:

| Sequence | Name | Icon | Target page | Authorization |
|---|---|---|---|---|
| 10 | Hjem | `fa-home` | 1 | — |
| 20 | Målinger | `fa-table-search` | 200 | — |
| 30 | Lab | `fa-flask` | 300 *(iteration 3 — add then)* | `is_lab` |
| 40 | Rapporter | `fa-bar-chart` | 400 *(iteration 4 — add then)* | `is_supervisor` |
| 50 | Admin | `fa-cogs` | 500 | Administration Rights |
| 51 | — Steder | (child of Admin) | 500 | Administration Rights |
| 52 | — Posisjoner | (child of Admin) | 510 | Administration Rights |
| 53 | — Ansatte | (child of Admin) | 520 | Administration Rights |

## 6. Mobile conventions (apply on every page)

* Number items: set **Settings → Virtual Keyboard = Decimal** so tablets
  open the numeric keypad.
* Buttons that operators tap with gloves: Template Options →
  **Size: Large**, and **Width: Stretch** inside modal drawers.
* Forms/modals on tablet: prefer **Modal Drawer** template over Modal Dialog
  (slides from the right, full height, easier to reach).
* Every report page gets a Cards or classic report **mobile alternative**
  where the guide says so — Interactive Grids are desktop-only by policy.
