--------------------------------------------------------------------------------
-- AM-Skjema : 04_views.sql
-- Read views used by reports, the dashboard and faceted search.
-- Pages always read from these views, never from the tables directly,
-- so display logic (status labels, progress counts) lives in ONE place.
-- Run after 03_seed_data.sql.
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- One row per measurement session, with location name, Norwegian status
-- label, and progress counters for the dashboard cards / badges.
--------------------------------------------------------------------------------
create or replace view v_am_sessions as
select s.id,
       s.session_no,
       s.session_seq,
       s.session_date,
       s.location_id,
       l.name                                   as location_name,
       s.status,
       case s.status
         when 'DRAFT'        then 'Utkast'
         when 'SAMPLING'     then 'Pågår'
         when 'AWAITING_LAB' then 'Venter på lab'
         when 'COMPLETED'    then 'Fullført'
         when 'APPROVED'     then 'Godkjent'
       end                                      as status_label,
       case s.status                            -- Universal Theme badge colors
         when 'DRAFT'        then 'u-color-37'
         when 'SAMPLING'     then 'u-color-31'
         when 'AWAITING_LAB' then 'u-color-15'
         when 'COMPLETED'    then 'u-color-5'
         when 'APPROVED'     then 'u-color-21'
       end                                      as status_css,
       s.is_trial,
       s.notes,
       s.created,
       s.created_by,
       (select count(*) from am_samples p
         where p.session_id = s.id
           and p.sample_kind = 'REGULAR')       as sample_count,
       (select count(*) from am_samples p
         where p.session_id = s.id
           and p.sample_kind = 'BLIND')         as blind_count,
       (select count(*) from am_samples p
         where p.session_id = s.id
           and p.sample_kind = 'REGULAR'
           and p.stop_at is not null)           as stopped_count,
       (select count(*) from am_samples p
         where p.session_id = s.id
           and p.filter_exposed_mg   is not null
           and p.filter_unexposed_mg is not null) as weighed_count
  from am_sessions s
  join am_locations l on l.id = s.location_id;

--------------------------------------------------------------------------------
-- One row per sample, flattened with session/location/employee info -
-- the source for sample reports, lab grids and trend charts.
--------------------------------------------------------------------------------
create or replace view v_am_samples as
select p.id,
       p.session_id,
       s.session_no,
       s.session_date,
       s.status                                 as session_status,
       s.location_id,
       l.name                                   as location_name,
       s.is_trial,
       p.sample_no,
       p.sample_kind,
       p.sample_seq,
       p.position_name,
       p.employee_id,
       e.employee_no,
       e.display_name                           as employee_name,
       p.place_vehicle,
       p.start_at,
       p.stop_at,
       p.flow_start_lpm,
       p.flow_stop_lpm,
       case when p.flow_start_lpm > 0
            then round(abs(p.flow_start_lpm - p.flow_stop_lpm)
                       / p.flow_start_lpm * 100, 1)
       end                                      as flow_drift_pct,
       p.sampling_min,
       p.volume_m3,
       p.filter_exposed_mg,
       p.filter_unexposed_mg,
       p.dust_conc_mgm3,
       p.f_dust_mgm3,
       p.f_gas_mgm3,
       p.comments
  from am_samples   p
  join am_sessions  s on s.id = p.session_id
  join am_locations l on l.id = s.location_id
  left join am_employees e on e.id = p.employee_id;
