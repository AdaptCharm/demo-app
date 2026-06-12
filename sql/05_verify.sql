--------------------------------------------------------------------------------
-- AM-Skjema : 05_verify.sql
-- Acceptance test: compare the calculated virtual columns against the
-- handwritten values on the original paper sheet AM 20.
-- Run in SQL Workshop > SQL Commands after the other scripts.
--
-- Expected outcome: every row shows MATCH except AM 20-2, where the sheet
-- says 4.8 but the correct value is 5.0 - a manual calculation error on
-- paper, found while building this app.
--------------------------------------------------------------------------------

with expected (sample_no, sheet_conc) as (
  select 'AM 20-1', to_number(null) from dual union all  -- blank on the sheet
  select 'AM 20-2',  4.8            from dual union all  -- handwritten (wrong)
  select 'AM 20-3',  4.6            from dual union all
  select 'AM 20-4', 45.2            from dual union all
  select 'AM 20-5', 229.3           from dual union all
  select 'AM 20-6', 90.1            from dual
)
select v.sample_no,
       v.volume_m3,
       v.dust_conc_mgm3   as calculated,
       x.sheet_conc       as handwritten,
       case
         when x.sheet_conc is null                then '(blank on sheet)'
         when v.dust_conc_mgm3 = x.sheet_conc     then 'MATCH'
         else 'DIFFERS - check!'
       end                as result
  from v_am_samples v
  left join expected x on x.sample_no = v.sample_no
 where v.session_no = 'AM 20'
   and v.sample_kind = 'REGULAR'
 order by v.sample_seq;

-- Blanks: the exposed/unexposed difference should be close to zero (QC)
select sample_no,
       filter_exposed_mg - filter_unexposed_mg as blank_diff_mg
  from v_am_samples
 where session_no = 'AM 20'
   and sample_kind = 'BLIND'
 order by sample_seq;
