# Setup instructions

How to stand up AM-Skjema in a fresh Oracle APEX workspace
(apex.oracle.com, OCI Autonomous Database, or on-prem APEX 22.2+).

## 1. Database objects

Open **SQL Workshop → SQL Scripts**, upload and run **in order**:

| # | Script | Creates |
|---|---|---|
| 1 | `sql/01_schema.sql` | Tables, constraints, virtual columns, audit/numbering triggers |
| 2 | `sql/02_am_pkg.sql` | `AM_PKG` (workflow + numbering) and the `am_samples` trigger |
| 3 | `sql/03_seed_data.sql` | Lookups + the transcribed paper sheet **AM 20** |
| 4 | `sql/04_views.sql` | `V_AM_SESSIONS`, `V_AM_SAMPLES` (page sources) |

Then open **SQL Workshop → SQL Commands** and run `sql/05_verify.sql`:
every AM 20 row must show `MATCH` — except **AM 20-2**, which is expected to
show `DIFFERS` (the paper sheet contains a handwriting calculation error;
the app's 5.0 is correct, the pen's 4.8 is not).

## 2. Re-running / resetting

Scripts are plain `CREATE` (not `CREATE OR REPLACE` for tables). To reset a
sandbox completely:

```sql
drop table am_samples purge;
drop table am_sessions purge;
drop table am_positions purge;
drop table am_employees purge;
drop table am_locations purge;
drop sequence am_session_seq;
drop package am_pkg;
drop view v_am_sessions;
drop view v_am_samples;
```

## 3. Build the application

Follow the page guides in order — start at
[docs/pages/README.md](pages/README.md). The first guide
(`00-application-setup.md`) creates the app itself, enables PWA, sets up
roles, LOVs and navigation; the rest are one guide per page.

## 4. Tablet installation (after iteration 1 is built)

1. Open the app URL in the tablet browser and log in.
2. Browser menu → **Add to Home Screen / Install app** (the PWA manifest
   makes it run standalone, full screen).
3. Verify the numeric keypad appears for flow/weight fields.
