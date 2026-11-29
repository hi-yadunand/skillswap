begin;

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
    created_at timestamptz not null default now()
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
    is_verified boolean, credits integer, avg_rating numeric, review_count integer
)
language sql stable security definer set search_path = ''
as $$
    select p.id, p.name, p.city, p.bio, p.photo_url, p.is_verified, p.credits, p.avg_rating, p.review_count
    from public.profiles p
    where p.id = (select auth.uid());
$$;

revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.my_profile() from public, anon, authenticated;
grant execute on function public.my_profile() to authenticated;

commit;
