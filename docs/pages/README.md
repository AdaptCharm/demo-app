# Page guides — index

One markdown file per APEX page (or tight group of pages). Each guide is a
complete recipe: open **App Builder**, follow it top to bottom, tick the
test checklist at the end. Build them in the order listed.

## Conventions

* Page numbering = the plan's page map
  ([docs/apex-app-plan.md §5](../apex-app-plan.md)):
  `1` dashboard · `1xx` wizard · `2xx` sessions · `3xx` lab ·
  `4xx` reports · `5xx` admin · modals get the parent's number +1.
* UI text is **Norwegian**; internal names (items, buttons, processes) are
  English/uppercase.
* Pages read from `V_AM_*` views and write through `AM_PKG` or standard
  form DML — never raw SQL with business logic on a page.
* Status values and transitions live in `AM_PKG` only.

## Iteration 1 — data model + CRUD (current)

| # | Guide | Page(s) |
|---|---|---|
| 1 | [00-application-setup.md](00-application-setup.md) | App, PWA, roles, LOVs, navigation |
| 2 | [500-admin.md](500-admin.md) | 500 Steder, 510 Posisjoner, 520 Ansatte |
| 3 | [200-sessions-list.md](200-sessions-list.md) | 200 Målinger (faceted search) |
| 4 | [201-session-form.md](201-session-form.md) | 201 Måling (modal form) |
| 5 | [210-session-detail.md](210-session-detail.md) | 210 detail + samples grid + workflow buttons |

**Definition of done:** type a real paper sheet into the app and the
calculated columns match the handwriting (also verified by `sql/05_verify.sql`).

## Iteration 2 — mobile field wizard (next)

| Guide | Page(s) |
|---|---|
| `01-dashboard.md` | 1 Dashboard (Ny måling + status cards) |
| `100-wizard-header.md` | 100 Wizard step 1: dato/sted |
| `110-wizard-samples.md` | 110 step 2 + modal 111 (add sample, "Start nå") |
| `112-stop-sample.md` | 112 stop modal ("Stopp nå", flow-drift warning) |
| `120-wizard-review.md` | 120 step 3: review, blinds, submit |

## Iteration 3 — lab

| Guide | Page(s) |
|---|---|
| `300-lab-worklist.md` | 300 Lab queue |
| `310-lab-weights.md` | 310 weight entry grid + modal 311 |

## Iteration 4 — reports

| Guide | Page(s) |
|---|---|
| `400-reports.md` | 400 trends, exports, A4-replica PDF |
