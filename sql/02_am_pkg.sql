--------------------------------------------------------------------------------
-- AM-Skjema : 02_am_pkg.sql
-- All business logic: sample numbering, status workflow, validations.
-- Pages call these procedures; they never implement logic themselves.
-- Run after 01_schema.sql.
--------------------------------------------------------------------------------

create or replace package am_pkg as

  ------------------------------------------------------------------------------
  -- Status values (mirror of the check constraint on am_sessions.status)
  ------------------------------------------------------------------------------
  c_draft        constant varchar2(20) := 'DRAFT';
  c_sampling     constant varchar2(20) := 'SAMPLING';
  c_awaiting_lab constant varchar2(20) := 'AWAITING_LAB';
  c_completed    constant varchar2(20) := 'COMPLETED';
  c_approved     constant varchar2(20) := 'APPROVED';

  ------------------------------------------------------------------------------
  -- Numbering. Locks the parent session row, returns next per-session
  -- sequence and the printable number ('AM 20-3' / 'AM 20 BLIND 1').
  -- Called from trigger am_samples_biu; can also be called directly.
  ------------------------------------------------------------------------------
  procedure assign_sample_no(
    p_session_id  in  number,
    p_sample_kind in  varchar2,
    o_sample_seq  out number,
    o_sample_no   out varchar2);

  ------------------------------------------------------------------------------
  -- Field phase
  ------------------------------------------------------------------------------
  function create_session(
    p_session_date in date,
    p_location_id  in number,
    p_is_trial     in varchar2 default 'N',
    p_notes        in varchar2 default null) return number;

  function add_sample(
    p_session_id     in number,
    p_sample_kind    in varchar2 default 'REGULAR',
    p_position_name  in varchar2 default null,
    p_employee_id    in number   default null,
    p_place_vehicle  in varchar2 default null,
    p_flow_start_lpm in number   default null,
    p_start_at       in date     default sysdate) return number;

  procedure stop_sample(
    p_sample_id     in number,
    p_flow_stop_lpm in number,
    p_stop_at       in date default sysdate);

  ------------------------------------------------------------------------------
  -- Status transitions (each validates before moving)
  ------------------------------------------------------------------------------
  procedure start_sampling  (p_session_id in number);  -- DRAFT        -> SAMPLING
  procedure submit_to_lab   (p_session_id in number);  -- SAMPLING     -> AWAITING_LAB
  procedure complete_session(p_session_id in number);  -- AWAITING_LAB -> COMPLETED
  procedure approve_session (p_session_id in number);  -- COMPLETED    -> APPROVED
  procedure reopen_session  (p_session_id in number);  -- one step back

end am_pkg;
/

create or replace package body am_pkg as

  e_invalid_transition constant number := -20001;
  e_validation         constant number := -20002;

  ------------------------------------------------------------------------------
  function lock_session(p_session_id in number) return am_sessions%rowtype is
    l_row am_sessions%rowtype;
  begin
    select * into l_row
      from am_sessions
     where id = p_session_id
       for update;
    return l_row;
  exception
    when no_data_found then
      raise_application_error(e_validation,
        'Måling med id ' || p_session_id || ' finnes ikke.');
  end lock_session;

  ------------------------------------------------------------------------------
  procedure set_status(
    p_session_id in number,
    p_from       in varchar2,
    p_to         in varchar2)
  is
    l_session am_sessions%rowtype;
  begin
    l_session := lock_session(p_session_id);

    if l_session.status <> p_from then
      raise_application_error(e_invalid_transition,
        'Måling ' || l_session.session_no || ' har status ' || l_session.status
        || ' og kan ikke endres til ' || p_to
        || ' (krever status ' || p_from || ').');
    end if;

    update am_sessions
       set status = p_to
     where id = p_session_id;
  end set_status;

  ------------------------------------------------------------------------------
  procedure assign_sample_no(
    p_session_id  in  number,
    p_sample_kind in  varchar2,
    o_sample_seq  out number,
    o_sample_no   out varchar2)
  is
    l_session am_sessions%rowtype;
  begin
    -- serialise per session so two tablets can't grab the same number
    l_session := lock_session(p_session_id);

    select nvl(max(sample_seq), 0) + 1
      into o_sample_seq
      from am_samples
     where session_id  = p_session_id
       and sample_kind = p_sample_kind;

    if p_sample_kind = 'BLIND' then
      o_sample_no := l_session.session_no || ' BLIND ' || o_sample_seq;
    else
      o_sample_no := l_session.session_no || '-' || o_sample_seq;
    end if;
  end assign_sample_no;

  ------------------------------------------------------------------------------
  function create_session(
    p_session_date in date,
    p_location_id  in number,
    p_is_trial     in varchar2 default 'N',
    p_notes        in varchar2 default null) return number
  is
    l_id number;
  begin
    insert into am_sessions (session_date, location_id, is_trial, notes, status)
    values (trunc(p_session_date), p_location_id, nvl(p_is_trial,'N'),
            p_notes, c_draft)
    returning id into l_id;
    return l_id;
  end create_session;

  ------------------------------------------------------------------------------
  function add_sample(
    p_session_id     in number,
    p_sample_kind    in varchar2 default 'REGULAR',
    p_position_name  in varchar2 default null,
    p_employee_id    in number   default null,
    p_place_vehicle  in varchar2 default null,
    p_flow_start_lpm in number   default null,
    p_start_at       in date     default sysdate) return number
  is
    l_session am_sessions%rowtype;
    l_id      number;
  begin
    l_session := lock_session(p_session_id);

    if l_session.status not in (c_draft, c_sampling) then
      raise_application_error(e_validation,
        'Kan ikke legge til prøver når måling ' || l_session.session_no
        || ' har status ' || l_session.status || '.');
    end if;

    -- sample_seq / sample_no are filled by trigger am_samples_biu
    insert into am_samples (session_id, sample_kind, position_name, employee_id,
                            place_vehicle, flow_start_lpm, start_at)
    values (p_session_id, nvl(p_sample_kind,'REGULAR'), p_position_name,
            p_employee_id, p_place_vehicle, p_flow_start_lpm, p_start_at)
    returning id into l_id;
    return l_id;
  end add_sample;

  ------------------------------------------------------------------------------
  procedure stop_sample(
    p_sample_id     in number,
    p_flow_stop_lpm in number,
    p_stop_at       in date default sysdate)
  is
    l_sample am_samples%rowtype;
  begin
    select * into l_sample
      from am_samples
     where id = p_sample_id
       for update;

    if l_sample.stop_at is not null then
      raise_application_error(e_validation,
        'Prøve ' || l_sample.sample_no || ' er allerede stoppet.');
    end if;

    update am_samples
       set stop_at       = p_stop_at,
           flow_stop_lpm = p_flow_stop_lpm,
           -- "Prøvetakingstid (min)": derived, but stored so it can be
           -- manually corrected afterwards if a pump stopped unnoticed
           sampling_min  = nvl(sampling_min,
                               round((p_stop_at - start_at) * 24 * 60))
     where id = p_sample_id;
  exception
    when no_data_found then
      raise_application_error(e_validation,
        'Prøve med id ' || p_sample_id || ' finnes ikke.');
  end stop_sample;

  ------------------------------------------------------------------------------
  procedure start_sampling(p_session_id in number) is
  begin
    set_status(p_session_id, c_draft, c_sampling);
  end start_sampling;

  ------------------------------------------------------------------------------
  procedure submit_to_lab(p_session_id in number) is
    l_open  number;
    l_total number;
  begin
    select count(*),
           count(case when sample_kind = 'REGULAR'
                       and (stop_at is null or flow_stop_lpm is null
                            or sampling_min is null)
                 then 1 end)
      into l_total, l_open
      from am_samples
     where session_id = p_session_id;

    if l_total = 0 then
      raise_application_error(e_validation,
        'Målingen har ingen prøver og kan ikke sendes til lab.');
    end if;
    if l_open > 0 then
      raise_application_error(e_validation,
        l_open || ' prøve(r) er ikke stoppet ennå. Stopp alle prøver før '
        || 'målingen sendes til lab.');
    end if;

    set_status(p_session_id, c_sampling, c_awaiting_lab);
  end submit_to_lab;

  ------------------------------------------------------------------------------
  procedure complete_session(p_session_id in number) is
    l_missing number;
  begin
    select count(*)
      into l_missing
      from am_samples
     where session_id = p_session_id
       and (filter_exposed_mg is null or filter_unexposed_mg is null);

    if l_missing > 0 then
      raise_application_error(e_validation,
        l_missing || ' prøve(r) mangler filtervekter. Registrer alle vekter '
        || 'før målingen fullføres.');
    end if;

    set_status(p_session_id, c_awaiting_lab, c_completed);
  end complete_session;

  ------------------------------------------------------------------------------
  procedure approve_session(p_session_id in number) is
  begin
    set_status(p_session_id, c_completed, c_approved);
  end approve_session;

  ------------------------------------------------------------------------------
  -- Moves a session exactly one step back in the lifecycle.
  ------------------------------------------------------------------------------
  procedure reopen_session(p_session_id in number) is
    l_session am_sessions%rowtype;
    l_to      varchar2(20);
  begin
    l_session := lock_session(p_session_id);

    l_to := case l_session.status
              when c_sampling     then c_draft
              when c_awaiting_lab then c_sampling
              when c_completed    then c_awaiting_lab
              when c_approved     then c_completed
            end;

    if l_to is null then
      raise_application_error(e_invalid_transition,
        'Måling ' || l_session.session_no || ' har status '
        || l_session.status || ' og kan ikke gjenåpnes.');
    end if;

    update am_sessions
       set status = l_to
     where id = p_session_id;
  end reopen_session;

end am_pkg;
/

--------------------------------------------------------------------------------
-- Numbering + audit trigger for am_samples (needs am_pkg, hence created here)
--------------------------------------------------------------------------------
create or replace trigger am_samples_biu
  before insert or update on am_samples for each row
begin
  if inserting and (:new.sample_seq is null or :new.sample_no is null) then
    am_pkg.assign_sample_no(
      p_session_id  => :new.session_id,
      p_sample_kind => :new.sample_kind,
      o_sample_seq  => :new.sample_seq,
      o_sample_no   => :new.sample_no);
  end if;
  if updating then
    :new.updated    := sysdate;
    :new.updated_by := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
  end if;
end;
/
