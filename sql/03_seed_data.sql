--------------------------------------------------------------------------------
-- AM-Skjema : 03_seed_data.sql
-- Lookup data + one complete measurement session transcribed from the
-- original paper sheet "AM 20" (20.05.26, Anodemontasje AP18, Badlageret).
-- That sheet doubles as the acceptance test for the calculated columns:
-- run 05_verify.sql afterwards and compare with the handwriting.
-- Run after 01_schema.sql and 02_am_pkg.sql.
--------------------------------------------------------------------------------

declare
  l_loc_id     number;
  l_session_id number;
begin
  ------------------------------------------------------------------------------
  -- Location + its measurement positions ("Navn" values seen on the sheet)
  ------------------------------------------------------------------------------
  insert into am_locations (name)
  values ('Anodemontasje AP18, Badlageret')
  returning id into l_loc_id;

  insert into am_positions (location_id, name)
  select l_loc_id, column_value
    from table(sys.odcivarchar2list(
           'Ved hoved',
           'Ved sør',
           'Ved inngang mellom Ny og gammel',
           'Ved Grizzly Kjellersta',
           'Ved bad haug',
           'Ved hoved Grizzly'));

  ------------------------------------------------------------------------------
  -- Example employees (replace with the real register before go-live)
  ------------------------------------------------------------------------------
  insert into am_employees (employee_no, display_name) values ('1001', 'Ola Nordmann');
  insert into am_employees (employee_no, display_name) values ('1002', 'Kari Nordmann');
  insert into am_employees (employee_no, display_name) values ('1003', 'Per Hansen');

  ------------------------------------------------------------------------------
  -- Session AM 20 - explicit session_seq, so the sheet number is preserved
  ------------------------------------------------------------------------------
  insert into am_sessions (session_seq, session_date, location_id, is_trial,
                           status, notes)
  values (20, date '2026-05-20', l_loc_id, 'Y', 'COMPLETED',
          'Transkribert fra papirskjema. Under forsøk.')
  returning id into l_session_id;

  ------------------------------------------------------------------------------
  -- The six regular samples. sample_seq/sample_no given explicitly (bulk load;
  -- the trigger only auto-numbers rows inserted without them).
  -- Start/stopp kl. were blank on the sheet, so sampling_min is set directly.
  ------------------------------------------------------------------------------
  insert into am_samples (session_id, sample_kind, sample_seq, sample_no,
                          position_name, flow_start_lpm, flow_stop_lpm,
                          sampling_min, filter_exposed_mg, filter_unexposed_mg)
  values (l_session_id, 'REGULAR', 1, 'AM 20-1',
          'Ved hoved', 2.00, 1.99, 411, 44.13, 44.00);

  insert into am_samples (session_id, sample_kind, sample_seq, sample_no,
                          position_name, place_vehicle, flow_start_lpm,
                          flow_stop_lpm, sampling_min, filter_exposed_mg,
                          filter_unexposed_mg)
  values (l_session_id, 'REGULAR', 2, 'AM 20-2',
          'Ved sør', 'Ny del, Ytre vinger', 2.00, 1.99, 423, 47.77, 43.55);

  insert into am_samples (session_id, sample_kind, sample_seq, sample_no,
                          position_name, flow_start_lpm, flow_stop_lpm,
                          sampling_min, filter_exposed_mg, filter_unexposed_mg)
  values (l_session_id, 'REGULAR', 3, 'AM 20-3',
          'Ved inngang mellom Ny og gammel', 2.00, 1.98, 424, 47.25, 43.41);

  insert into am_samples (session_id, sample_kind, sample_seq, sample_no,
                          position_name, place_vehicle, flow_start_lpm,
                          flow_stop_lpm, sampling_min, filter_exposed_mg,
                          filter_unexposed_mg)
  values (l_session_id, 'REGULAR', 4, 'AM 20-4',
          'Ved Grizzly Kjellersta', 'Kjellersta', 2.00, 2.00, 439, 85.76, 46.10);

  insert into am_samples (session_id, sample_kind, sample_seq, sample_no,
                          position_name, flow_start_lpm, flow_stop_lpm,
                          sampling_min, filter_exposed_mg, filter_unexposed_mg)
  values (l_session_id, 'REGULAR', 5, 'AM 20-5',
          'Ved bad haug', 2.00, 2.00, 425, 238.78, 43.86);

  insert into am_samples (session_id, sample_kind, sample_seq, sample_no,
                          position_name, place_vehicle, flow_start_lpm,
                          flow_stop_lpm, sampling_min, filter_exposed_mg,
                          filter_unexposed_mg)
  values (l_session_id, 'REGULAR', 6, 'AM 20-6',
          'Ved hoved', 'Grizzly', 2.00, 1.98, 426, 121.10, 44.72);

  ------------------------------------------------------------------------------
  -- The two field blanks (no pump, only weights - used for QC)
  ------------------------------------------------------------------------------
  insert into am_samples (session_id, sample_kind, sample_seq, sample_no,
                          filter_exposed_mg, filter_unexposed_mg)
  values (l_session_id, 'BLIND', 1, 'AM 20 BLIND 1', 46.43, 46.38);

  insert into am_samples (session_id, sample_kind, sample_seq, sample_no,
                          filter_exposed_mg, filter_unexposed_mg)
  values (l_session_id, 'BLIND', 2, 'AM 20 BLIND 2', 50.12, 50.06);

  commit;
end;
/

-- New sessions continue after the transcribed sheet
alter sequence am_session_seq restart start with 21;
