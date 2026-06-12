# AM-Skjema — Digital Arbeidsmiljømålingsskjema (Oracle APEX)

[![Made with Oracle APEX](https://img.shields.io/badge/Made%20with-Oracle%20APEX-orange?style=for-the-badge&logo=oracle)](https://apex.oracle.com/)
[![Mobile First](https://img.shields.io/badge/Mobile-First%20PWA-blue?style=for-the-badge)](docs/apex-app-plan.md)

A mobile-first Oracle APEX application that replaces the handwritten A4
**Arbeidsmiljømålingsskjema** (work environment measurement form) — 20–30
sheets per day, filled out by pen — with a tablet app, a guided wizard and
automatic calculations.

> Since APEX apps are built visually in App Builder, this repository
> *mimics* a codebase: all SQL is real, runnable scripts, and every APEX
> page has a step-by-step build guide. Open App Builder next to the guide
> and follow it top to bottom.

---

## 🚀 Key features

* **Field wizard**: register samples in three steps on the tablet — one-tap
  "Start nå"/"Stopp nå" timestamps, automatic sample numbering
  (`AM 20-1` … `AM 20 BLIND 2`).
* **Two-phase workflow**: field crew records flows and times; the lab
  enters filter weights later. Status lifecycle
  `Utkast → Pågår → Venter på lab → Fullført → Godkjent`.
* **Calculations that cannot be wrong**: extracted volume and dust
  concentration are *virtual columns* in the database — transcribing the
  original paper sheet even exposed a handwritten calculation error
  (AM 20-2: pen says 4.8, the math says 5.0).
* **Dashboard**: live cards for ongoing measurements, lab queue and today's
  results.
* **Reports**: faceted search over all sessions, trend charts, Excel
  export, printable A4 replica for the archive.

## 🛠️ Oracle APEX components used

### SQL Workshop (database)
* Tables `AM_SESSIONS`, `AM_SAMPLES`, `AM_LOCATIONS`, `AM_POSITIONS`,
  `AM_EMPLOYEES` with virtual columns and check constraints.
* Package `AM_PKG` — all business logic: per-session sample numbering,
  status transitions with validation, stop-sample timestamping.
* Views `V_AM_SESSIONS` / `V_AM_SAMPLES` — the only sources pages read from.

### App Builder (frontend)
* **Faceted Search + Cards** for browsing sessions (touch friendly).
* **Modal Drawer forms** and a 3-step **wizard** for field registration.
* **Interactive Grid** for desk work (transcription, lab weights, admin).
* **PWA enabled** — installs on the tablet home screen, runs standalone.
* **Access Control** roles: `FIELD`, `LAB`, `SUPERVISOR`, `ADMIN`.

## 📂 Repository structure

```text
├── docs/
│   ├── apex-app-plan.md         # Full plan: architecture, diagrams, iterations
│   ├── SETUP_INSTRUCTIONS.md    # Stand up a fresh workspace
│   └── pages/                   # One step-by-step App Builder guide per page
│       ├── README.md            # Build order + conventions
│       ├── 00-application-setup.md
│       ├── 200-sessions-list.md
│       ├── 201-session-form.md
│       ├── 210-session-detail.md
│       └── 500-admin.md
├── sql/
│   ├── 01_schema.sql            # Tables, virtual columns, triggers (DDL)
│   ├── 02_am_pkg.sql            # PL/SQL business logic
│   ├── 03_seed_data.sql         # Lookups + the transcribed paper sheet AM 20
│   ├── 04_views.sql             # Page/report sources
│   └── 05_verify.sql            # Acceptance test against the paper sheet
└── README.md
```

## ⚡ Quick start

1. **SQL Workshop → SQL Scripts**: run `sql/01…04` in order, then
   `sql/05_verify.sql` in SQL Commands (expect `MATCH` on every row except
   the known paper error on AM 20-2).
2. **App Builder**: follow [docs/pages/README.md](docs/pages/README.md)
   guide by guide.
3. Details: [docs/SETUP_INSTRUCTIONS.md](docs/SETUP_INSTRUCTIONS.md).

## 🗺️ Roadmap

| Iteration | Scope | Status |
|---|---|---|
| 1 | Data model, `AM_PKG`, CRUD pages, admin | ✅ scripts + guides in repo |
| 2 | Dashboard + mobile field wizard (pages 1, 100–120) | ⏳ next |
| 3 | Lab workflow (300/310), full lifecycle locks | — |
| 4 | Reports, exports, A4-replica PDF, rollout | — |
| 5 | SSO, limit-value alerts, balance integration, offline | — |

Full plan with ER/state/flow diagrams: [docs/apex-app-plan.md](docs/apex-app-plan.md).
