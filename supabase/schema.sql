begin;

-- Profile bootstrap and catalog
create table public.profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    name text not null default '',
    phone text,
    photo_url text,
    city text not null default '',
    bio text not null default '',
    is_verified boolean not null default false,
    credits integer not null default 3 check (credits >= 0),
    avg_rating numeric(2,1) not null default 0 check (avg_rating between 0 and 5),
    review_count integer not null default 0 check (review_count >= 0),
    created_at timestamptz not null default now(),
    onboarded_at timestamptz,
    time_zone text not null default 'Asia/Kolkata',
    interest_categories text[] not null default '{}'
);

create table public.skills (
    id serial primary key,
    name text not null unique,
    category text not null check (category in (
        'Music', 'Coding', 'Cooking', 'Languages', 'Design', 'Fitness',
        'Academics', 'Photography', 'Business', 'Crafts'
    ))
);

create table public.groups (
    id uuid primary key default gen_random_uuid(),
    name text not null,
    description text not null default '',
    skill_id integer not null references public.skills(id),
    category text not null,
    city text not null default '',
    cover_url text,
    is_online boolean not null default false,
    created_by uuid not null references public.profiles(id),
    member_count integer not null default 0 check (member_count >= 0),
    created_at timestamptz not null default now()
);

create table public.events (
    id uuid primary key default gen_random_uuid(),
    group_id uuid references public.groups(id),
    host_id uuid not null references public.profiles(id),
    skill_id integer not null references public.skills(id),
    title text not null,
    description text not null default '',
    cover_url text,
    mode text not null check (mode in ('online', 'in_person')),
    venue_name text,
    address text,
    lat double precision,
    lng double precision,
    meeting_link text,
    starts_at timestamptz not null,
    duration_min integer not null default 60 check (duration_min > 0),
    capacity integer not null default 10 check (capacity between 2 and 100),
    credit_cost integer not null default 1 check (credit_cost between 1 and 3),
    attendee_count integer not null default 0 check (attendee_count between 0 and capacity),
    status text not null default 'scheduled' check (status in ('scheduled', 'completed', 'cancelled')),
    created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.skills enable row level security;
alter table public.groups enable row level security;
alter table public.events enable row level security;

create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
    insert into public.profiles (id, name)
    values (new.id, left(coalesce(
        nullif(btrim(new.raw_user_meta_data ->> 'name'), ''),
        nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''),
        'New member'
    ), 120))
    on conflict (id) do nothing;
    return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

create function public.my_profile()
returns table (
    id uuid, name text, city text, bio text, photo_url text,
    is_verified boolean, credits integer, avg_rating numeric, review_count integer, onboarded_at timestamptz
)
language sql stable security definer set search_path = ''
as $$
    select p.id, p.name, p.city, p.bio, p.photo_url, p.is_verified, p.credits, p.avg_rating, p.review_count, p.onboarded_at
    from public.profiles p
    where p.id = (select auth.uid());
$$;

revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.my_profile() from public, anon, authenticated;
grant execute on function public.my_profile() to authenticated;

create function public.my_phone() returns text
language sql stable security definer set search_path = ''
as $$
    select p.phone from public.profiles p where p.id = (select auth.uid());
$$;
revoke all on function public.my_phone() from public, anon, authenticated;
grant execute on function public.my_phone() to authenticated;

-- Onboarding and preferences
create table public.user_skills (
    id bigint generated always as identity primary key,
    user_id uuid not null references public.profiles(id) on delete cascade,
    skill_id integer not null references public.skills(id),
    type text not null check (type in ('teach', 'learn')),
    level text not null check (level in ('beginner', 'intermediate', 'advanced')),
    unique (user_id, skill_id, type)
);

create table public.availability (
    id bigint generated always as identity primary key,
    user_id uuid not null references public.profiles(id) on delete cascade,
    day_of_week integer not null check (day_of_week between 0 and 6),
    start_time time not null,
    end_time time not null,
    check (start_time < end_time),
    unique (user_id, day_of_week, start_time)
);

create table public.group_members (
    group_id uuid not null references public.groups(id) on delete cascade,
    user_id uuid not null references public.profiles(id) on delete cascade,
    role text not null check (role in ('member', 'organizer')),
    joined_at timestamptz not null default now(),
    primary key (group_id, user_id)
);

alter table public.user_skills enable row level security;
alter table public.availability enable row level security;
alter table public.group_members enable row level security;

create function public.save_onboarding(
    p_name text, p_city text, p_photo_url text, p_teaches jsonb, p_learns integer[],
    p_interests text[], p_availability jsonb, p_time_zone text, p_groups uuid[], p_bio text default null
)
returns table (
    id uuid, name text, city text, bio text, photo_url text,
    is_verified boolean, credits integer, avg_rating numeric, review_count integer,
    onboarded_at timestamptz
)
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    requested_group uuid;
begin
    if member_id is null then
        raise exception 'Sign in to continue';
    end if;
    if coalesce(length(btrim(p_name)), 0) not between 1 and 120
        or coalesce(length(btrim(p_city)), 0) not between 1 and 120
        or coalesce(length(p_bio), 0) > 600
        or coalesce(cardinality(p_learns), 0) = 0
        or coalesce(cardinality(p_groups), 0) > 50
        or not exists (select 1 from pg_catalog.pg_timezone_names where pg_timezone_names.name = p_time_zone)
    then
        raise exception 'Enter a name and city and select at least one skill to learn';
    end if;
    if exists (
        select 1 from unnest(p_interests) as interest(value)
        where interest.value is null or interest.value not in (
            'Music', 'Coding', 'Cooking', 'Languages', 'Design', 'Fitness',
            'Academics', 'Photography', 'Business', 'Crafts'
        )
    ) then
        raise exception 'Choose valid interest categories';
    end if;
    if exists (
        select 1
        from jsonb_to_recordset(p_availability) as slot(day_of_week integer, start_minute integer, end_minute integer)
        where day_of_week is null or day_of_week not between 0 and 6
           or start_minute is null or start_minute not between 0 and 1439
           or end_minute is null or end_minute not between 1 and 1440 or start_minute >= end_minute
    ) then
        raise exception 'Enter valid availability intervals';
    end if;
    if exists (
        select 1
        from jsonb_array_elements(p_availability) with ordinality as first_slot(value, position)
        join jsonb_array_elements(p_availability) with ordinality as second_slot(value, position)
            on first_slot.position < second_slot.position
           and first_slot.value ->> 'day_of_week' = second_slot.value ->> 'day_of_week'
           and (first_slot.value ->> 'start_minute')::integer < (second_slot.value ->> 'end_minute')::integer
           and (second_slot.value ->> 'start_minute')::integer < (first_slot.value ->> 'end_minute')::integer
    ) then
        raise exception 'Enter non-overlapping availability intervals';
    end if;

    update public.profiles p set
        name = btrim(p_name), city = btrim(p_city), bio = coalesce(btrim(p_bio), p.bio),
        photo_url = p_photo_url, interest_categories = coalesce(p_interests, '{}'),
        time_zone = p_time_zone, onboarded_at = coalesce(p.onboarded_at, now())
    where p.id = member_id;
    if not found then
        raise exception 'Profile unavailable';
    end if;

    delete from public.user_skills where user_id = member_id;
    insert into public.user_skills (user_id, skill_id, type, level)
    select member_id, skill_key::integer, 'teach', skill_level
    from jsonb_each_text(p_teaches) as item(skill_key, skill_level);
    insert into public.user_skills (user_id, skill_id, type, level)
    select member_id, skill_id, 'learn', 'beginner'
    from (select distinct unnest(p_learns) as skill_id) requested;

    delete from public.availability where user_id = member_id;
    insert into public.availability (user_id, day_of_week, start_time, end_time)
    select member_id, day_of_week, time '00:00' + start_minute * interval '1 minute',
        case when end_minute = 1440 then time '24:00'
             else time '00:00' + end_minute * interval '1 minute' end
    from jsonb_to_recordset(p_availability) as slot(day_of_week integer, start_minute integer, end_minute integer);

    for requested_group in select distinct unnest(p_groups) order by 1 loop
        perform 1 from public.groups g where g.id = requested_group for update;
        if not found then
            raise exception 'A selected group is unavailable';
        end if;
        insert into public.group_members (group_id, user_id, role)
        values (requested_group, member_id, 'member')
        on conflict (group_id, user_id) do nothing;
        if found then
            update public.groups g set member_count = member_count + 1 where g.id = requested_group;
        end if;
    end loop;

    return query select * from public.my_profile();
end;
$$;

revoke all on function public.save_onboarding(text, text, text, jsonb, integer[], text[], jsonb, text, uuid[], text)
    from public, anon, authenticated;
grant execute on function public.save_onboarding(text, text, text, jsonb, integer[], text[], jsonb, text, uuid[], text)
    to authenticated;

create function public.my_onboarding_preferences() returns jsonb
language sql stable security definer set search_path = ''
as $$
    select jsonb_build_object(
        'teaches', coalesce((
            select jsonb_object_agg(u.skill_id, u.level)
            from public.user_skills u where u.user_id = p.id and u.type = 'teach'
        ), '{}'),
        'learns', coalesce((
            select jsonb_agg(u.skill_id order by u.skill_id)
            from public.user_skills u where u.user_id = p.id and u.type = 'learn'
        ), '[]'),
        'interests', to_jsonb(p.interest_categories),
        'availability', coalesce((
            select jsonb_agg(jsonb_build_object(
                'day_of_week', a.day_of_week,
                'start_minute', (extract(epoch from a.start_time) / 60)::integer,
                'end_minute', (extract(epoch from a.end_time) / 60)::integer
            ) order by a.day_of_week, a.start_time)
            from public.availability a where a.user_id = p.id
        ), '[]'),
        'groups', coalesce((
            select jsonb_agg(m.group_id)
            from public.group_members m where m.user_id = p.id
        ), '[]')
    )
    from public.profiles p where p.id = (select auth.uid());
$$;

revoke all on function public.my_onboarding_preferences() from public, anon, authenticated;
grant execute on function public.my_onboarding_preferences() to authenticated;

-- Discovery and blocking relationships
create table public.blocks (
    blocker_id uuid not null references public.profiles(id) on delete cascade,
    blocked_id uuid not null references public.profiles(id) on delete cascade,
    primary key (blocker_id, blocked_id),
    check (blocker_id <> blocked_id)
);
alter table public.blocks enable row level security;
revoke all on public.blocks from anon, authenticated;

create function public.get_recommended_events() returns setof public.events
language sql stable security definer set search_path = ''
as $$
    select e.*
    from public.events e
    join public.profiles viewer on viewer.id = (select auth.uid())
    join public.profiles host on host.id = e.host_id
    left join public.groups g on g.id = e.group_id
    where e.status = 'scheduled' and e.starts_at > now() and e.attendee_count < e.capacity
      and not exists (
          select 1 from public.blocks b
          where b.blocker_id = viewer.id and b.blocked_id = e.host_id
      )
    order by exists (
        select 1 from public.user_skills u
        where u.user_id = viewer.id and u.skill_id = e.skill_id and u.type = 'learn'
    ) desc,
    (e.mode = 'online' or (
        viewer.city <> '' and lower(coalesce(g.city, host.city)) = lower(viewer.city)
    )) desc,
    e.starts_at, host.avg_rating desc,
    exists (
        select 1 from public.group_members m
        where m.user_id = viewer.id and m.group_id = g.id
    ) desc, e.title, e.id
    limit 40;
$$;

create function public.get_recommended_groups() returns setof public.groups
language sql stable security definer set search_path = ''
as $$
    select g.*
    from public.groups g
    join public.profiles viewer on viewer.id = (select auth.uid())
    where not exists (
        select 1 from public.group_members m where m.group_id = g.id and m.user_id = viewer.id
    ) and not exists (
        select 1 from public.blocks b where b.blocker_id = viewer.id and b.blocked_id = g.created_by
    )
    order by exists (
        select 1 from public.user_skills u where u.user_id = viewer.id and u.skill_id = g.skill_id
    ) desc, (viewer.city <> '' and lower(viewer.city) = lower(g.city)) desc,
    g.member_count desc, g.name, g.id
    limit 40;
$$;

revoke all on function public.get_recommended_events() from public, anon, authenticated;
revoke all on function public.get_recommended_groups() from public, anon, authenticated;
grant execute on function public.get_recommended_events() to authenticated;
grant execute on function public.get_recommended_groups() to authenticated;

-- Group membership and event RSVPs
create table public.rsvps (
    event_id uuid not null references public.events(id) on delete cascade,
    user_id uuid not null references public.profiles(id) on delete cascade,
    status text not null check (status in ('going', 'waitlist', 'cancelled', 'attended')),
    created_at timestamptz not null default now(),
    primary key (event_id, user_id)
);
alter table public.rsvps enable row level security;
create index rsvps_queue on public.rsvps (event_id, created_at, user_id) where status = 'waitlist';
create index rsvps_by_member on public.rsvps (user_id, event_id);

create function public.is_group_member(p_group_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
    select exists (
        select 1 from public.group_members m where m.group_id = p_group_id and m.user_id = (select auth.uid())
    );
$$;

create function public.can_view_event_attendees(p_event_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
    select exists (
        select 1 from public.events e where e.id = p_event_id and e.host_id = (select auth.uid())
    ) or exists (
        select 1 from public.rsvps r
        where r.event_id = p_event_id and r.user_id = (select auth.uid()) and r.status in ('going', 'waitlist', 'attended')
    );
$$;

create function public.join_group(p_group_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
begin
    if member_id is null then raise exception 'Sign in to continue'; end if;
    perform 1 from public.groups g where g.id = p_group_id for update;
    if not found then raise exception 'Group unavailable'; end if;
    insert into public.group_members (group_id, user_id, role)
    values (p_group_id, member_id, 'member') on conflict (group_id, user_id) do nothing;
    if found then
        update public.groups set member_count = member_count + 1 where id = p_group_id;
    end if;
end;
$$;

create function public.leave_group(p_group_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    organizer uuid;
begin
    if member_id is null then raise exception 'Sign in to continue'; end if;
    select g.created_by into organizer from public.groups g where g.id = p_group_id for update;
    if not found then return; end if;
    if organizer = member_id then raise exception 'The group creator needs to stay an organizer'; end if;
    delete from public.group_members where group_id = p_group_id and user_id = member_id;
    if found then
        update public.groups set member_count = member_count - 1 where id = p_group_id;
    end if;
end;
$$;

create function public.rsvp_event(p_event_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    event public.events%rowtype;
    balance integer;
    next_status text;
begin
    if member_id is null then raise exception 'Sign in to continue'; end if;
    select * into event from public.events where id = p_event_id for update;
    if not found or event.status <> 'scheduled' or event.starts_at <= clock_timestamp() then
        raise exception 'RSVPs are closed for this event';
    end if;
    if event.host_id = member_id then raise exception 'Hosts cannot RSVP to their own events'; end if;
    if exists (
        select 1 from public.rsvps
        where event_id = p_event_id and user_id = member_id and status <> 'cancelled'
    ) then raise exception 'You already have an RSVP for this event'; end if;
    select credits into balance from public.profiles where id = member_id;
    if balance is null or balance < event.credit_cost then raise exception 'Insufficient credits'; end if;
    next_status := case when event.attendee_count < event.capacity then 'going' else 'waitlist' end;
    insert into public.rsvps (event_id, user_id, status, created_at)
    values (p_event_id, member_id, next_status, clock_timestamp())
    on conflict (event_id, user_id) do update
        set status = excluded.status, created_at = excluded.created_at;
    if next_status = 'going' then
        update public.events set attendee_count = attendee_count + 1 where id = p_event_id;
    end if;
end;
$$;

create function public.cancel_rsvp(p_event_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    event public.events%rowtype;
    old_status text;
    promoted uuid;
begin
    if member_id is null then raise exception 'Sign in to continue'; end if;
    select * into event from public.events where id = p_event_id for update;
    if not found or event.status <> 'scheduled' or event.starts_at <= clock_timestamp() then
        raise exception 'RSVP cancellation is closed for this event';
    end if;
    select status into old_status from public.rsvps
    where event_id = p_event_id and user_id = member_id;
    if not found or old_status = 'cancelled' then return; end if;
    update public.rsvps set status = 'cancelled' where event_id = p_event_id and user_id = member_id;
    if old_status = 'going' then
        select user_id into promoted from public.rsvps
        where event_id = p_event_id and status = 'waitlist' order by created_at, user_id limit 1;
        if found then
            update public.rsvps set status = 'going' where event_id = p_event_id and user_id = promoted;
        else
            update public.events set attendee_count = attendee_count - 1 where id = p_event_id;
        end if;
    end if;
end;
$$;

create function public.my_rsvps()
returns table (event_id uuid, user_id uuid, status text, created_at timestamptz, "position" bigint)
language sql stable security definer set search_path = ''
as $$
    select r.event_id, r.user_id, r.status, r.created_at,
        case when r.status = 'waitlist' then 1 + (
            select count(*) from public.rsvps earlier
            where earlier.event_id = r.event_id and earlier.status = 'waitlist'
              and (earlier.created_at, earlier.user_id) < (r.created_at, r.user_id)
        ) end
    from public.rsvps r where r.user_id = (select auth.uid());
$$;

create function public.get_event_attendees(p_event_id uuid)
returns table (id uuid, name text, photo_url text, role text)
language sql stable security definer set search_path = ''
as $$
    select p.id, p.name, p.photo_url, null::text
    from public.rsvps r join public.profiles p on p.id = r.user_id
    where r.event_id = p_event_id and r.status in ('going', 'attended')
      and public.can_view_event_attendees(p_event_id)
    order by r.created_at, p.id;
$$;

create function public.get_group_members(p_group_id uuid)
returns table (id uuid, name text, photo_url text, role text)
language sql stable security definer set search_path = ''
as $$
    select p.id, p.name, p.photo_url, m.role
    from public.group_members m join public.profiles p on p.id = m.user_id
    where m.group_id = p_group_id and public.is_group_member(p_group_id)
    order by (m.role = 'organizer') desc, p.name, p.id;
$$;

revoke all on function public.is_group_member(uuid), public.can_view_event_attendees(uuid),
    public.join_group(uuid), public.leave_group(uuid), public.rsvp_event(uuid), public.cancel_rsvp(uuid),
    public.my_rsvps(), public.get_event_attendees(uuid), public.get_group_members(uuid)
from public, anon, authenticated;
grant execute on function public.is_group_member(uuid), public.can_view_event_attendees(uuid),
    public.join_group(uuid), public.leave_group(uuid), public.rsvp_event(uuid), public.cancel_rsvp(uuid),
    public.my_rsvps(), public.get_event_attendees(uuid), public.get_group_members(uuid)
to authenticated;

-- Sessions and credit ledger
create table public.sessions (
    id uuid primary key default gen_random_uuid(),
    teacher_id uuid not null references public.profiles(id) on delete cascade,
    learner_id uuid not null references public.profiles(id) on delete cascade,
    skill_id integer not null references public.skills(id),
    mode text not null check (mode in ('online', 'in_person')),
    scheduled_at timestamptz not null,
    duration_min integer not null default 60 check (duration_min in (60, 120, 180)),
    status text not null default 'requested' check (status in ('requested', 'accepted', 'declined', 'completed', 'cancelled')),
    meeting_link text,
    created_at timestamptz not null default now(),
    check (teacher_id <> learner_id)
);
alter table public.sessions enable row level security;
create index sessions_by_teacher on public.sessions (teacher_id, scheduled_at);
create index sessions_by_learner on public.sessions (learner_id, scheduled_at);

create table public.credit_transactions (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references public.profiles(id) on delete cascade,
    event_id uuid references public.events(id) on delete cascade,
    session_id uuid references public.sessions(id) on delete cascade,
    amount integer not null,
    reason text not null check (reason in ('event_host', 'event_attendee', 'event_unpaid', 'session_teacher', 'session_learner')),
    created_at timestamptz not null default now(),
    check (num_nonnulls(event_id, session_id) = 1)
);
alter table public.credit_transactions enable row level security;
create unique index credit_event_member on public.credit_transactions (event_id, user_id) where event_id is not null;
create unique index credit_session_member on public.credit_transactions (session_id, user_id) where session_id is not null;
create index credit_history on public.credit_transactions (user_id, created_at desc);

-- Publishing, host check-in, and settlement
create function public.create_group(p_values jsonb) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
    owner_id uuid := auth.uid();
    group_id uuid := coalesce((p_values ->> 'id')::uuid, gen_random_uuid());
    skill_id integer := (p_values ->> 'skill_id')::integer;
    category text;
begin
    if owner_id is null then raise exception 'Sign in to continue'; end if;
    if exists (select 1 from public.groups g where g.id = group_id and g.created_by = owner_id) then
        return group_id;
    end if;
    select s.category into category from public.skills s where s.id = skill_id;
    if category is null or coalesce(length(btrim(p_values ->> 'name')), 0) not between 1 and 120
        or coalesce(length(btrim(p_values ->> 'city')), 0) not between 1 and 120
        or coalesce(length(btrim(p_values ->> 'description')), 0) = 0
    then raise exception 'Complete the group details before publishing'; end if;

    insert into public.groups (id, name, description, skill_id, category, city, cover_url, is_online, created_by, member_count)
    values (group_id, btrim(p_values ->> 'name'), btrim(p_values ->> 'description'), skill_id, category,
        btrim(p_values ->> 'city'), p_values ->> 'cover_url', coalesce((p_values ->> 'is_online')::boolean, false), owner_id, 1)
    on conflict (id) do nothing;
    if not exists (select 1 from public.groups g where g.id = group_id and g.created_by = owner_id) then
        raise exception 'Group unavailable';
    end if;

    insert into public.group_members (group_id, user_id, role) values (group_id, owner_id, 'organizer')
    on conflict on constraint group_members_pkey do nothing;
    return group_id;
end;
$$;

create function public.create_event(p_values jsonb) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
    owner_id uuid := auth.uid();
    new_id uuid := coalesce((p_values ->> 'id')::uuid, gen_random_uuid());
    target_group uuid := (p_values ->> 'group_id')::uuid;
    skill integer := (p_values ->> 'skill_id')::integer;
    event_mode text := p_values ->> 'mode';
    starts timestamptz := (p_values ->> 'starts_at')::timestamptz;
    duration integer := coalesce((p_values ->> 'duration_min')::integer, 60);
    capacity integer := coalesce((p_values ->> 'capacity')::integer, 10);
    cost integer := coalesce((p_values ->> 'credit_cost')::integer, 1);
    latitude double precision := (p_values ->> 'lat')::double precision;
    longitude double precision := (p_values ->> 'lng')::double precision;
begin
    if owner_id is null then raise exception 'Sign in to continue'; end if;
    if exists (select 1 from public.events e where e.id = new_id and e.host_id = owner_id) then
        return new_id;
    end if;
    if target_group is not null then
        perform 1 from public.groups g where g.id = target_group for update;
        if not found or not exists (
            select 1 from public.group_members m
            where m.group_id = target_group and m.user_id = owner_id and m.role = 'organizer'
        ) then raise exception 'Only organizers can publish events in this group'; end if;
    end if;
    if skill is null or not exists (select 1 from public.skills s where s.id = skill)
        or coalesce(length(btrim(p_values ->> 'title')), 0) not between 1 and 120
        or coalesce(length(btrim(p_values ->> 'description')), 0) = 0
        or starts is null or starts <= clock_timestamp()
        or duration not between 15 and 720 or capacity not between 2 and 100 or cost not between 1 and 3
        or event_mode is null or event_mode not in ('online', 'in_person')
    then raise exception 'Complete the event details before publishing'; end if;
    if event_mode = 'in_person' and (
        coalesce(length(btrim(p_values ->> 'venue_name')), 0) = 0
        or coalesce(length(btrim(p_values ->> 'address')), 0) = 0
        or latitude is null or latitude not between -90 and 90
        or longitude is null or longitude not between -180 and 180
    ) then raise exception 'Enter a venue and pin its address'; end if;

    insert into public.events (
        id, group_id, host_id, skill_id, title, description, cover_url, mode, venue_name, address,
        lat, lng, meeting_link, starts_at, duration_min, capacity, credit_cost
    ) values (
        new_id, target_group, owner_id, skill, btrim(p_values ->> 'title'), btrim(p_values ->> 'description'),
        p_values ->> 'cover_url', event_mode,
        case when event_mode = 'in_person' then btrim(p_values ->> 'venue_name') end,
        case when event_mode = 'in_person' then btrim(p_values ->> 'address') end,
        case when event_mode = 'in_person' then latitude end,
        case when event_mode = 'in_person' then longitude end,
        case when event_mode = 'online' then 'https://meet.jit.si/SkillSwap-' || new_id::text end,
        starts, duration, capacity, cost
    ) on conflict (id) do nothing;
    if not exists (select 1 from public.events e where e.id = new_id and e.host_id = owner_id) then
        raise exception 'Event unavailable';
    end if;
    return new_id;
end;
$$;

create function public.complete_event(p_event_id uuid, p_attendee_ids uuid[] default null) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    owner_id uuid := auth.uid();
    event public.events%rowtype;
    checked_in uuid[];
    attendee uuid;
    delta integer;
    earnings integer := 0;
begin
    select * into event from public.events where id = p_event_id for update;
    if not found or owner_id is null or event.host_id <> owner_id then
        raise exception 'Only the host can complete this event';
    end if;
    if event.status = 'completed' then return; end if;
    if event.status <> 'scheduled' or event.starts_at > clock_timestamp() then
        raise exception 'You can complete the event after it starts';
    end if;

    select coalesce(array_agg(r.user_id order by r.user_id), '{}') into checked_in
    from public.rsvps r
    where r.event_id = p_event_id and r.status = 'going'
      and (p_attendee_ids is null or r.user_id = any(p_attendee_ids));
    if p_attendee_ids is not null and not (p_attendee_ids <@ checked_in) then
        raise exception 'An attendee is no longer on the check-in list';
    end if;

    perform p.id from public.profiles p
    where p.id = owner_id or p.id = any(checked_in)
    order by p.id for update;
    foreach attendee in array checked_in loop
        update public.profiles set credits = credits - event.credit_cost
        where id = attendee and credits >= event.credit_cost;
        delta := case when found then -event.credit_cost else 0 end;
        earnings := earnings - delta;
        insert into public.credit_transactions (user_id, event_id, amount, reason)
        values (attendee, p_event_id, delta, case when delta = 0 then 'event_unpaid' else 'event_attendee' end);
    end loop;

    update public.profiles set credits = credits + earnings where id = owner_id;
    insert into public.credit_transactions (user_id, event_id, amount, reason)
    values (owner_id, p_event_id, earnings, 'event_host');
    update public.rsvps
    set status = case when user_id = any(checked_in) then 'attended' else 'cancelled' end
    where event_id = p_event_id and status in ('going', 'waitlist');
    update public.events set status = 'completed', attendee_count = cardinality(checked_in) where id = p_event_id;
end;
$$;

create function public.cancel_event(p_event_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    owner_id uuid := auth.uid();
    event public.events%rowtype;
begin
    select * into event from public.events where id = p_event_id for update;
    if not found or owner_id is null or event.host_id <> owner_id then
        raise exception 'Only the host can cancel this event';
    end if;
    if event.status = 'cancelled' then return; end if;
    if event.status <> 'scheduled' or event.starts_at <= clock_timestamp() then
        raise exception 'Events can be cancelled before they start';
    end if;
    update public.rsvps set status = 'cancelled' where event_id = p_event_id and status in ('going', 'waitlist');
    update public.events set status = 'cancelled', attendee_count = 0 where id = p_event_id;
end;
$$;

revoke all on function public.create_group(jsonb), public.create_event(jsonb),
    public.complete_event(uuid, uuid[]), public.cancel_event(uuid) from public, anon, authenticated;
grant execute on function public.create_group(jsonb), public.create_event(jsonb),
    public.complete_event(uuid, uuid[]), public.cancel_event(uuid) to authenticated;

-- Conversations, reports, and reviews
create table public.messages (
    id uuid primary key default gen_random_uuid(),
    group_id uuid references public.groups(id) on delete cascade,
    event_id uuid references public.events(id) on delete cascade,
    session_id uuid references public.sessions(id) on delete cascade,
    sender_id uuid not null references public.profiles(id) on delete cascade,
    body text not null check (length(btrim(body)) between 1 and 2000),
    created_at timestamptz not null default now(),
    check (num_nonnulls(group_id, event_id, session_id) = 1)
);
alter table public.messages enable row level security;
create index messages_by_group on public.messages (group_id, created_at desc);
create index messages_by_event on public.messages (event_id, created_at desc);
create index messages_by_session on public.messages (session_id, created_at desc);
alter publication supabase_realtime add table public.messages;

create table public.reports (
    id uuid primary key default gen_random_uuid(),
    reporter_id uuid not null references public.profiles(id) on delete cascade,
    reported_id uuid references public.profiles(id) on delete cascade,
    event_id uuid references public.events(id) on delete cascade,
    group_id uuid references public.groups(id) on delete cascade,
    reason text not null check (length(btrim(reason)) between 1 and 1000),
    created_at timestamptz not null default now(),
    check (num_nonnulls(reported_id, event_id, group_id) = 1)
);
alter table public.reports enable row level security;

create table public.reviews (
    id uuid primary key default gen_random_uuid(),
    event_id uuid references public.events(id) on delete cascade,
    session_id uuid references public.sessions(id) on delete cascade,
    reviewer_id uuid not null references public.profiles(id) on delete cascade,
    reviewee_id uuid not null references public.profiles(id) on delete cascade,
    rating integer not null check (rating between 1 and 5),
    comment text not null default '' check (length(comment) <= 1000),
    created_at timestamptz not null default now(),
    check (num_nonnulls(event_id, session_id) = 1),
    check (reviewer_id <> reviewee_id)
);
alter table public.reviews enable row level security;
create unique index review_event_attendee on public.reviews (event_id, reviewer_id) where event_id is not null;
create unique index review_session_participant on public.reviews (session_id, reviewer_id) where session_id is not null;
create index reviews_by_reviewee on public.reviews (reviewee_id, created_at desc);

create function public.has_blocked_relationship(p_person_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
    select exists (
        select 1 from public.blocks b
        where (b.blocker_id = (select auth.uid()) and b.blocked_id = p_person_id)
           or (b.blocked_id = (select auth.uid()) and b.blocker_id = p_person_id)
    );
$$;

create function public.can_access_chat(p_group_id uuid, p_event_id uuid, p_session_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
    select num_nonnulls(p_group_id, p_event_id, p_session_id) = 1 and (
        (p_group_id is not null and public.is_group_member(p_group_id) and exists (
            select 1 from public.groups g where g.id = p_group_id and not public.has_blocked_relationship(g.created_by)
        )) or (p_event_id is not null and public.can_view_event_attendees(p_event_id) and exists (
            select 1 from public.events e where e.id = p_event_id and not public.has_blocked_relationship(e.host_id)
        )) or exists (
            select 1 from public.sessions s where s.id = p_session_id
              and s.status in ('requested', 'accepted', 'completed')
              and (select auth.uid()) in (s.teacher_id, s.learner_id)
              and not public.has_blocked_relationship(
                  case when s.teacher_id = (select auth.uid()) then s.learner_id else s.teacher_id end
              )
        )
    );
$$;

create function public.get_chat_summaries() returns setof public.messages
language sql stable security invoker set search_path = ''
as $$
    select distinct on (m.group_id, m.event_id, m.session_id) m.*
    from public.messages m
    order by m.group_id, m.event_id, m.session_id, m.created_at desc, m.id desc;
$$;

create function public.send_message(p_kind text, p_subject_id uuid, p_body text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    target_group uuid := case when p_kind = 'group' then p_subject_id end;
    target_event uuid := case when p_kind = 'event' then p_subject_id end;
    target_session uuid := case when p_kind = 'session' then p_subject_id end;
begin
    if member_id is null or not public.can_access_chat(target_group, target_event, target_session) then
        raise exception 'This conversation is unavailable';
    end if;
    insert into public.messages (group_id, event_id, session_id, sender_id, body)
    values (target_group, target_event, target_session, member_id, btrim(p_body));
end;
$$;

create function public.set_blocked(p_person_id uuid, p_blocked boolean) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
begin
    if member_id is null or p_person_id = member_id or p_person_id is null or p_blocked is null then
        raise exception 'Choose another member';
    end if;
    if p_blocked then
        insert into public.blocks (blocker_id, blocked_id)
        values (member_id, p_person_id) on conflict (blocker_id, blocked_id) do nothing;
    else
        delete from public.blocks where blocker_id = member_id and blocked_id = p_person_id;
    end if;
end;
$$;

create function public.report_content(p_kind text, p_subject_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
begin
    if member_id is null or p_subject_id is null or p_kind is null or p_kind not in ('person', 'event', 'group')
        or coalesce(length(btrim(p_reason)), 0) not between 1 and 1000
    then raise exception 'Enter a reason for the report'; end if;
    insert into public.reports (reporter_id, reported_id, event_id, group_id, reason)
    values (
        member_id, case when p_kind = 'person' then p_subject_id end,
        case when p_kind = 'event' then p_subject_id end,
        case when p_kind = 'group' then p_subject_id end, btrim(p_reason)
    );
end;
$$;

create function public.refresh_review_summary(p_person_id uuid) returns void
language sql security definer set search_path = ''
as $$
    update public.profiles p set
        avg_rating = summary.score, review_count = summary.total
    from (
        select coalesce(round(avg(r.rating), 1), 0) as score, count(*)::integer as total
        from public.reviews r where r.reviewee_id = p_person_id
    ) summary
    where p.id = p_person_id;
$$;

create function public.submit_review(p_event_id uuid, p_rating integer, p_comment text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    host uuid;
begin
    select e.host_id into host from public.events e where e.id = p_event_id and e.status = 'completed';
    if member_id is null or host is null or host = member_id or not exists (
        select 1 from public.rsvps r where r.event_id = p_event_id and r.user_id = member_id and r.status = 'attended'
    ) then raise exception 'Reviews are available after you attend a completed event'; end if;
    perform 1 from public.profiles p where p.id = host for update;
    insert into public.reviews (event_id, reviewer_id, reviewee_id, rating, comment)
    values (p_event_id, member_id, host, p_rating, btrim(coalesce(p_comment, '')))
    on conflict (event_id, reviewer_id) where event_id is not null do nothing;
    if not found then raise exception 'You already reviewed this event'; end if;
    perform public.refresh_review_summary(host);
end;
$$;

revoke all on function public.has_blocked_relationship(uuid), public.can_access_chat(uuid, uuid, uuid),
    public.get_chat_summaries(), public.send_message(text, uuid, text), public.set_blocked(uuid, boolean),
    public.report_content(text, uuid, text), public.refresh_review_summary(uuid), public.submit_review(uuid, integer, text)
from public, anon, authenticated;
grant execute on function public.has_blocked_relationship(uuid), public.can_access_chat(uuid, uuid, uuid),
    public.get_chat_summaries(), public.send_message(text, uuid, text), public.set_blocked(uuid, boolean),
    public.report_content(text, uuid, text), public.submit_review(uuid, integer, text)
to authenticated;

-- 1:1 booking and session settlement
create function public.get_teacher_options(p_teacher_id uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
    select jsonb_build_object(
        'time_zone', p.time_zone,
        'skills', coalesce((
            select jsonb_agg(to_jsonb(s) order by s.name) from public.user_skills u join public.skills s on s.id = u.skill_id
            where u.user_id = p.id and u.type = 'teach'
        ), '[]'),
        'availability', coalesce((
            select jsonb_agg(jsonb_build_object(
                'day_of_week', a.day_of_week,
                'start_minute', (extract(epoch from a.start_time) / 60)::integer,
                'end_minute', (extract(epoch from a.end_time) / 60)::integer
            ) order by a.day_of_week, a.start_time)
            from public.availability a where a.user_id = p.id
        ), '[]')
    )
    from public.profiles p
    where p.id = p_teacher_id and (select auth.uid()) is not null
      and p.id <> (select auth.uid()) and not public.has_blocked_relationship(p.id);
$$;

create function public.request_session(
    p_id uuid, p_teacher_id uuid, p_skill_id integer, p_mode text, p_starts_at timestamptz, p_duration integer
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    zone text;
    local_start timestamp;
    local_end timestamp;
    ends_at timestamptz;
    balance integer;
begin
    if member_id is null or p_id is null or p_teacher_id is null or p_teacher_id = member_id then
        raise exception 'Choose another member to book a session';
    end if;
    if exists (select 1 from public.sessions s where s.id = p_id and s.learner_id = member_id) then return; end if;
    if p_starts_at is null or p_duration is null or p_duration not in (60, 120, 180)
        or p_mode is null or p_mode not in ('online', 'in_person')
        or public.has_blocked_relationship(p_teacher_id)
    then raise exception 'Choose a valid session'; end if;

    perform p.id from public.profiles p where p.id in (member_id, p_teacher_id) order by p.id for update;
    if exists (select 1 from public.sessions s where s.id = p_id and s.learner_id = member_id) then return; end if;
    select p.time_zone into zone from public.profiles p where p.id = p_teacher_id;
    select p.credits into balance from public.profiles p where p.id = member_id;
    if balance is null or balance < p_duration / 60 then raise exception 'Insufficient credits'; end if;
    if zone is null or p_starts_at <= clock_timestamp() or not exists (
        select 1 from public.user_skills u
        where u.user_id = p_teacher_id and u.skill_id = p_skill_id and u.type = 'teach'
    ) then raise exception 'Choose a skill and a future time this member offers'; end if;

    ends_at := p_starts_at + p_duration * interval '1 minute';
    local_start := p_starts_at at time zone zone;
    local_end := ends_at at time zone zone;
    if not exists (
        select 1 from public.availability a
        where a.user_id = p_teacher_id and a.day_of_week = extract(dow from local_start)
          and local_start >= local_start::date + a.start_time and local_end <= local_start::date + a.end_time
          and local_end > local_start
    ) then raise exception 'The selected time is outside this teacher’s availability'; end if;
    if exists (
        select 1 from public.sessions s
        where s.status in ('requested', 'accepted')
          and (s.teacher_id in (member_id, p_teacher_id) or s.learner_id in (member_id, p_teacher_id))
          and s.scheduled_at < ends_at and s.scheduled_at + s.duration_min * interval '1 minute' > p_starts_at
    ) then raise exception 'That time has already been booked'; end if;

    insert into public.sessions (id, teacher_id, learner_id, skill_id, mode, scheduled_at, duration_min, meeting_link)
    values (p_id, p_teacher_id, member_id, p_skill_id, p_mode, p_starts_at, p_duration,
        case when p_mode = 'online' then 'https://meet.jit.si/SkillSwap-' || p_id::text end);
end;
$$;

create function public.respond_to_session(p_session_id uuid, p_accept boolean) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    entry public.sessions%rowtype;
    next_status text := case when p_accept then 'accepted' else 'declined' end;
    balance integer;
begin
    select * into entry from public.sessions where id = p_session_id for update;
    if not found or member_id is null or entry.teacher_id <> member_id or p_accept is null then
        raise exception 'Only the teacher can respond';
    end if;
    if entry.status = next_status then return; end if;
    if entry.status <> 'requested' or entry.scheduled_at <= clock_timestamp() then
        raise exception 'This request is no longer pending';
    end if;
    if p_accept then
        if public.has_blocked_relationship(entry.learner_id) then raise exception 'This request is unavailable'; end if;
        perform p.id from public.profiles p where p.id in (entry.teacher_id, entry.learner_id) order by p.id for update;
        select credits into balance from public.profiles where id = entry.learner_id;
        if balance is null or balance < entry.duration_min / 60 then raise exception 'Insufficient credits'; end if;
    end if;
    update public.sessions set status = next_status where id = p_session_id;
end;
$$;

create function public.cancel_session(p_session_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    entry public.sessions%rowtype;
begin
    select * into entry from public.sessions where id = p_session_id for update;
    if not found or member_id is null or member_id not in (entry.teacher_id, entry.learner_id) then
        raise exception 'This session is unavailable';
    end if;
    if entry.status = 'cancelled' then return; end if;
    if entry.status <> 'requested' and (entry.status <> 'accepted' or entry.scheduled_at <= clock_timestamp()) then
        raise exception 'This session can no longer be cancelled';
    end if;
    update public.sessions set status = 'cancelled' where id = p_session_id;
end;
$$;

create function public.complete_session(p_session_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    entry public.sessions%rowtype;
    cost integer;
begin
    select * into entry from public.sessions where id = p_session_id for update;
    if not found or member_id is null or entry.teacher_id <> member_id then
        raise exception 'Only the teacher can complete this session';
    end if;
    if entry.status = 'completed' then return; end if;
    if entry.status <> 'accepted' or entry.scheduled_at + entry.duration_min * interval '1 minute' > clock_timestamp() then
        raise exception 'You can complete the session after it ends';
    end if;

    cost := entry.duration_min / 60;
    perform p.id from public.profiles p where p.id in (entry.teacher_id, entry.learner_id) order by p.id for update;
    update public.profiles set credits = credits - cost where id = entry.learner_id and credits >= cost;
    if not found then raise exception 'Insufficient credits'; end if;
    update public.profiles set credits = credits + cost where id = entry.teacher_id;
    insert into public.credit_transactions (user_id, session_id, amount, reason) values
        (entry.learner_id, p_session_id, -cost, 'session_learner'),
        (entry.teacher_id, p_session_id, cost, 'session_teacher');
    update public.sessions set status = 'completed' where id = p_session_id;
end;
$$;

create function public.submit_session_review(p_session_id uuid, p_rating integer, p_comment text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
    reviewee uuid;
begin
    select case when s.teacher_id = member_id then s.learner_id else s.teacher_id end into reviewee
    from public.sessions s where s.id = p_session_id and s.status = 'completed'
      and member_id in (s.teacher_id, s.learner_id);
    if reviewee is null then raise exception 'Reviews are available after a completed session'; end if;
    perform 1 from public.profiles p where p.id = reviewee for update;
    insert into public.reviews (session_id, reviewer_id, reviewee_id, rating, comment)
    values (p_session_id, member_id, reviewee, p_rating, btrim(coalesce(p_comment, '')))
    on conflict (session_id, reviewer_id) where session_id is not null do nothing;
    if not found then raise exception 'You already reviewed this session'; end if;
    perform public.refresh_review_summary(reviewee);
end;
$$;

revoke all on function public.get_teacher_options(uuid), public.request_session(uuid, uuid, integer, text, timestamptz, integer),
    public.respond_to_session(uuid, boolean), public.cancel_session(uuid), public.complete_session(uuid),
    public.submit_session_review(uuid, integer, text)
from public, anon, authenticated;
grant execute on function public.get_teacher_options(uuid), public.request_session(uuid, uuid, integer, text, timestamptz, integer),
    public.respond_to_session(uuid, boolean), public.cancel_session(uuid), public.complete_session(uuid),
    public.submit_session_review(uuid, integer, text)
to authenticated;

-- Account requests
create table public.account_deletion_requests (
    user_id uuid primary key references public.profiles(id) on delete cascade,
    requested_at timestamptz not null default now()
);
alter table public.account_deletion_requests enable row level security;

create function public.request_account_deletion() returns void
language plpgsql security definer set search_path = ''
as $$
declare
    member_id uuid := auth.uid();
begin
    if member_id is null then raise exception 'Sign in to continue'; end if;
    insert into public.account_deletion_requests (user_id) values (member_id)
    on conflict (user_id) do nothing;
end;
$$;

revoke all on function public.request_account_deletion() from public, anon, authenticated;
grant execute on function public.request_account_deletion() to authenticated;

commit;
