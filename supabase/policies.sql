begin;

revoke all on public.profiles, public.skills, public.groups, public.events from anon, authenticated;
grant select (id, name, city, bio, photo_url, is_verified, avg_rating, review_count)
    on public.profiles to authenticated;
grant select on public.skills, public.groups, public.events to authenticated;

create policy profiles_read on public.profiles for select to authenticated using (true);
create policy skills_read on public.skills for select to authenticated using (true);
create policy groups_read on public.groups for select to authenticated using (true);
create policy events_read on public.events for select to authenticated using (true);

commit;
