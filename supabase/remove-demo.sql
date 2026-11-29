-- Remove the optional people, groups, and events seeded by seed.sql.
-- The shared skill catalog remains.
begin;

delete from public.events
where id between 'f0000000-0000-4000-a500-000000000001' and 'f0000000-0000-4000-a500-000000000012';

delete from public.groups
where id between 'e0000000-0000-4000-a500-000000000001' and 'e0000000-0000-4000-a500-000000000008';

delete from auth.users
where id between 'd0000000-0000-4000-a500-000000000001' and 'd0000000-0000-4000-a500-000000000008'
  and raw_user_meta_data @> '{"skillswap_demo":true}'::jsonb;

commit;
