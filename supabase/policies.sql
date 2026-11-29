begin;

revoke all on public.profiles, public.skills, public.groups, public.events from anon, authenticated;
grant select (id, name, city, bio, photo_url, is_verified, avg_rating, review_count)
    on public.profiles to authenticated;
grant select on public.skills, public.groups, public.events to authenticated;

create policy profiles_read on public.profiles for select to authenticated using (true);
create policy skills_read on public.skills for select to authenticated using (true);
create policy groups_read on public.groups for select to authenticated using (true);
create policy events_read on public.events for select to authenticated using (true);

revoke all on public.user_skills, public.availability, public.group_members from anon, authenticated;
grant select on public.user_skills, public.availability, public.group_members to authenticated;

create policy user_skills_read on public.user_skills for select to authenticated using (true);
create policy availability_read on public.availability for select to authenticated using (auth.uid() = user_id);
create policy memberships_read on public.group_members for select to authenticated
    using ((select auth.uid()) = user_id or public.is_group_member(group_id));

revoke all on public.rsvps from anon, authenticated;
grant select on public.rsvps to authenticated;
create policy rsvps_read on public.rsvps for select to authenticated
    using ((select auth.uid()) = user_id
        or (status in ('going', 'attended') and public.can_view_event_attendees(event_id)));

create policy avatars_insert_own on storage.objects for insert to authenticated
    with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy avatars_select_own on storage.objects for select to authenticated
    using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy avatars_update_own on storage.objects for update to authenticated
    using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
    with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

revoke all on public.credit_transactions from anon, authenticated;
grant select on public.credit_transactions to authenticated;
create policy credit_history_read on public.credit_transactions for select to authenticated
    using (user_id = (select auth.uid()));

create policy covers_insert_own on storage.objects for insert to authenticated
    with check (bucket_id = 'covers' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy covers_select_own on storage.objects for select to authenticated
    using (bucket_id = 'covers' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy covers_update_own on storage.objects for update to authenticated
    using (bucket_id = 'covers' and (storage.foldername(name))[1] = (select auth.uid())::text)
    with check (bucket_id = 'covers' and (storage.foldername(name))[1] = (select auth.uid())::text);

revoke all on public.messages, public.reports, public.reviews, public.blocks from anon, authenticated;
grant select on public.messages, public.reports, public.reviews, public.blocks to authenticated;
grant select on public.reviews to anon;

create policy messages_read on public.messages for select to authenticated
    using (public.can_access_chat(group_id, event_id, session_id)
        and not public.has_blocked_relationship(sender_id));

create policy reports_read_own on public.reports for select to authenticated
    using (reporter_id = (select auth.uid()));

create policy reviews_read on public.reviews for select to anon, authenticated using (true);

create policy blocks_read_own on public.blocks for select to authenticated
    using (blocker_id = (select auth.uid()));

revoke all on public.sessions from anon, authenticated;
grant select on public.sessions to authenticated;
create policy sessions_read on public.sessions for select to authenticated
    using ((select auth.uid()) in (teacher_id, learner_id));

revoke all on public.account_deletion_requests from anon, authenticated;
grant select on public.account_deletion_requests to authenticated;
create policy deletion_requests_read_own on public.account_deletion_requests for select to authenticated
    using (user_id = (select auth.uid()));

commit;
