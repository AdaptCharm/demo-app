# Page 200 — Målinger (session list with faceted search)

| | |
|---|---|
| **Iteration** | 1 |
| **Page type** | Faceted Search |
| **Source** | `V_AM_SESSIONS` |
| **Authorization** | Must Not Be Public |
| **Navigation** | Menu entry *Målinger* |

The browse/find page for all measurement sessions — replaces flipping
through the paper archive. Mobile-first: results render as **Cards**, the
facets collapse into a filter button on small screens (Universal Theme does
this automatically).

## 1. Create the page

1. **Create Page → Faceted Search**
2. Page Number `200`, Name `Målinger`
3. Data Source: Table/View `V_AM_SESSIONS`
4. Display As: **Cards** (not Report — cards work on the tablet)

## 2. Facets (region *Search*)

Keep/create these facets, remove anything else the wizard generated:

| Facet | Type | Settings |
|---|---|---|
| `P200_SEARCH` | Search | Searches `SESSION_NO`, `LOCATION_NAME`, `NOTES` |
| `P200_STATUS` | Checkbox Group | LOV `LOV_STATUS`, Show Counts: On |
| `P200_LOCATION_ID` | Checkbox Group | LOV `LOV_LOCATIONS`, Show Counts: On |
| `P200_SESSION_DATE` | Range | Manual Entry: On, format `DD.MM.YYYY` |
| `P200_IS_TRIAL` | Radio Group | Static: `Under forsøk;Y`, `Ordinær;N` |

## 3. Results region (Cards)

Cards region attributes:

| Attribute | Value |
|---|---|
| Layout | Grid, 3 columns desktop / 1 column mobile (default responsive) |
| Title | `&SESSION_NO.` — `&LOCATION_NAME.` |
| Subtitle | `&SESSION_DATE.` |
| Body | `&SAMPLE_COUNT. prøver · &STOPPED_COUNT. stoppet · &WEIGHED_COUNT. veid` |
| Badge | Column `STATUS_LABEL` |
| Card Primary Action | Redirect to page **210**, set `P210_ID` = `&ID.` |

To color the status badge, add to the card a **Media/Icon → Initials** or
simpler: set the card's **CSS Classes** column to `STATUS_CSS` (the view
returns a `u-color-NN` class per status).

## 4. Buttons

| Button | Position | Behavior |
|---|---|---|
| `NY_MALING` ("Ny måling") | Search region, Next | Redirect to page **201** (modal), Clear Cache `201`. Template options: **Hot**, Size **Large**. *(In iteration 2 this is re-pointed to wizard page 100.)* |

## 5. Test checklist

- [ ] Seed session **AM 20** appears with badge *Fullført* and body
      `6 prøver · 6 stoppet · 8 veid`.
- [ ] Filtering Status = *Fullført* shows it; *Utkast* hides it.
- [ ] On a phone-sized window the facets collapse into a filter button and
      cards stack in one column.
- [ ] Tapping the card opens page 210 with the right session.
