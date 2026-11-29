-- Shared skills and optional demo fixtures. Run after schema.sql and policies.sql.
begin;

insert into public.skills (name, category) values
    ('Guitar', 'Music'),
    ('Keyboard', 'Music'),
    ('Drums', 'Music'),
    ('Singing', 'Music'),
    ('Ukulele', 'Music'),
    ('Music Production', 'Music'),
    ('Figma', 'Design'),
    ('Illustration', 'Design'),
    ('UI Design', 'Design'),
    ('Motion Design', 'Design'),
    ('Typography', 'Design'),
    ('Interior Design', 'Design'),
    ('Python', 'Coding'),
    ('Web Development', 'Coding'),
    ('Swift', 'Coding'),
    ('Java', 'Coding'),
    ('SQL', 'Coding'),
    ('Git', 'Coding'),
    ('Indian Cooking', 'Cooking'),
    ('Baking', 'Cooking'),
    ('Meal Prep', 'Cooking'),
    ('Coffee', 'Cooking'),
    ('Vegetarian Cooking', 'Cooking'),
    ('Fermentation', 'Cooking'),
    ('Spoken English', 'Languages'),
    ('Hindi', 'Languages'),
    ('Kannada', 'Languages'),
    ('Tamil', 'Languages'),
    ('Spanish', 'Languages'),
    ('French', 'Languages'),
    ('Yoga', 'Fitness'),
    ('Running', 'Fitness'),
    ('Strength Training', 'Fitness'),
    ('Mobility', 'Fitness'),
    ('Dance', 'Fitness'),
    ('Badminton', 'Fitness'),
    ('Chess', 'Academics'),
    ('Math Tutoring', 'Academics'),
    ('Physics', 'Academics'),
    ('Statistics', 'Academics'),
    ('Study Skills', 'Academics'),
    ('Essay Writing', 'Academics'),
    ('Photography', 'Photography'),
    ('Portraits', 'Photography'),
    ('Street Photography', 'Photography'),
    ('Video Editing', 'Photography'),
    ('Lighting', 'Photography'),
    ('Mobile Photography', 'Photography'),
    ('Excel', 'Business'),
    ('Public Speaking', 'Business'),
    ('Marketing', 'Business'),
    ('Product Management', 'Business'),
    ('Interview Skills', 'Business'),
    ('Bookkeeping', 'Business'),
    ('Knitting', 'Crafts'),
    ('Crochet', 'Crafts'),
    ('Origami', 'Crafts'),
    ('Pottery', 'Crafts'),
    ('Sewing', 'Crafts'),
    ('Woodworking', 'Crafts')
on conflict (name) do nothing;

insert into auth.users (id, email, aud, role, raw_user_meta_data) values
    ('d0000000-0000-4000-a500-000000000001'::uuid, 'demo-1@skillswap.invalid', 'authenticated', 'authenticated', jsonb_build_object('name', 'Mira Menon', 'skillswap_demo', true)),
    ('d0000000-0000-4000-a500-000000000002'::uuid, 'demo-2@skillswap.invalid', 'authenticated', 'authenticated', jsonb_build_object('name', 'Kavya Rao', 'skillswap_demo', true)),
    ('d0000000-0000-4000-a500-000000000003'::uuid, 'demo-3@skillswap.invalid', 'authenticated', 'authenticated', jsonb_build_object('name', 'Rohan Shetty', 'skillswap_demo', true)),
    ('d0000000-0000-4000-a500-000000000004'::uuid, 'demo-4@skillswap.invalid', 'authenticated', 'authenticated', jsonb_build_object('name', 'Priya Nair', 'skillswap_demo', true)),
    ('d0000000-0000-4000-a500-000000000005'::uuid, 'demo-5@skillswap.invalid', 'authenticated', 'authenticated', jsonb_build_object('name', 'Aarav Shah', 'skillswap_demo', true)),
    ('d0000000-0000-4000-a500-000000000006'::uuid, 'demo-6@skillswap.invalid', 'authenticated', 'authenticated', jsonb_build_object('name', 'Meera Iyer', 'skillswap_demo', true)),
    ('d0000000-0000-4000-a500-000000000007'::uuid, 'demo-7@skillswap.invalid', 'authenticated', 'authenticated', jsonb_build_object('name', 'Nikhil Das', 'skillswap_demo', true)),
    ('d0000000-0000-4000-a500-000000000008'::uuid, 'demo-8@skillswap.invalid', 'authenticated', 'authenticated', jsonb_build_object('name', 'Diya Singh', 'skillswap_demo', true))
on conflict (id) do nothing;

update public.profiles p set city = 'Bangalore', onboarded_at = coalesce(p.onboarded_at, now())
where p.id between 'd0000000-0000-4000-a500-000000000001' and 'd0000000-0000-4000-a500-000000000008'
  and p.id in (select id from auth.users where raw_user_meta_data @> '{"skillswap_demo":true}'::jsonb);

insert into public.groups (id, created_by, skill_id, name, description, category, city, is_online)
select demo.id, demo.host_id, s.id, demo.name, demo.description, s.category, 'Bangalore', demo.is_online
from (values
    ('e0000000-0000-4000-a500-000000000001'::uuid, 'd0000000-0000-4000-a500-000000000001'::uuid, 'Guitar', 'Bangalore Guitar Circle', 'Bring your guitar and learn songs with other beginners.', false),
    ('e0000000-0000-4000-a500-000000000002'::uuid, 'd0000000-0000-4000-a500-000000000002'::uuid, 'Figma', 'Design After Class', 'Practice design together and share feedback on your work.', true),
    ('e0000000-0000-4000-a500-000000000003'::uuid, 'd0000000-0000-4000-a500-000000000003'::uuid, 'Python', 'Python Beginners Koramangala', 'Work through small projects with other programmers.', false),
    ('e0000000-0000-4000-a500-000000000004'::uuid, 'd0000000-0000-4000-a500-000000000004'::uuid, 'Spoken English', 'Spoken English Practice Club', 'Practice conversation through short activities.', true),
    ('e0000000-0000-4000-a500-000000000005'::uuid, 'd0000000-0000-4000-a500-000000000005'::uuid, 'Chess', 'Weekend Chess', 'Play friendly games and share one move you learned.', false),
    ('e0000000-0000-4000-a500-000000000006'::uuid, 'd0000000-0000-4000-a500-000000000006'::uuid, 'Yoga', 'Bangalore Yoga Circle', 'Learn a routine you can keep up at home.', false),
    ('e0000000-0000-4000-a500-000000000007'::uuid, 'd0000000-0000-4000-a500-000000000007'::uuid, 'Photography', 'The Bangalore Photo Walk', 'Walk through the city and try a new way of seeing it.', false),
    ('e0000000-0000-4000-a500-000000000008'::uuid, 'd0000000-0000-4000-a500-000000000008'::uuid, 'Public Speaking', 'Public Speaking Practice', 'Build confidence with short talks and useful feedback.', true)
) as demo(id, host_id, skill, name, description, is_online)
join public.skills s on s.name = demo.skill
on conflict (id) do nothing;

insert into public.group_members (group_id, user_id, role)
select id, created_by, 'organizer' from public.groups
where id between 'e0000000-0000-4000-a500-000000000001' and 'e0000000-0000-4000-a500-000000000008'
on conflict (group_id, user_id) do nothing;

update public.groups g set member_count = (select count(*) from public.group_members m where m.group_id = g.id)
where g.id between 'e0000000-0000-4000-a500-000000000001' and 'e0000000-0000-4000-a500-000000000008';

insert into public.events (
    id, group_id, host_id, skill_id, title, description, mode, venue_name,
    lat, lng, meeting_link, starts_at, status
)
select demo.id, g.id, g.created_by, g.skill_id, demo.title, g.description,
    case when demo.venue is null then 'online' else 'in_person' end,
    demo.venue, pin.lat, pin.lng, case when demo.venue is null then 'https://meet.jit.si/SkillSwap-' || demo.id::text end,
    now() + demo.day_offset * interval '1 day',
    case when demo.day_offset < 0 then 'completed' else 'scheduled' end
from (values
    ('f0000000-0000-4000-a500-000000000001'::uuid, 'e0000000-0000-4000-a500-000000000001'::uuid, 'Beginner Guitar Jam', 'Cubbon Park', 1),
    ('f0000000-0000-4000-a500-000000000002'::uuid, 'e0000000-0000-4000-a500-000000000002'::uuid, 'Intro to Figma', null, 2),
    ('f0000000-0000-4000-a500-000000000003'::uuid, 'e0000000-0000-4000-a500-000000000003'::uuid, 'Build your first Python script', 'Koramangala', 3),
    ('f0000000-0000-4000-a500-000000000004'::uuid, 'e0000000-0000-4000-a500-000000000004'::uuid, 'Conversation over coffee', null, 4),
    ('f0000000-0000-4000-a500-000000000005'::uuid, 'e0000000-0000-4000-a500-000000000005'::uuid, 'Chess for new players', 'Jayanagar', 5),
    ('f0000000-0000-4000-a500-000000000006'::uuid, 'e0000000-0000-4000-a500-000000000006'::uuid, 'Sunday yoga basics', 'Indiranagar', 6),
    ('f0000000-0000-4000-a500-000000000007'::uuid, 'e0000000-0000-4000-a500-000000000007'::uuid, 'Street photography walk', 'Malleswaram', 7),
    ('f0000000-0000-4000-a500-000000000008'::uuid, 'e0000000-0000-4000-a500-000000000008'::uuid, 'Two-minute talks', null, 8),
    ('f0000000-0000-4000-a500-000000000009'::uuid, 'e0000000-0000-4000-a500-000000000001'::uuid, 'Play your first song', 'JP Nagar', 10),
    ('f0000000-0000-4000-a500-000000000010'::uuid, 'e0000000-0000-4000-a500-000000000002'::uuid, 'Portfolio feedback', null, 12),
    ('f0000000-0000-4000-a500-000000000011'::uuid, 'e0000000-0000-4000-a500-000000000003'::uuid, 'Python starter night', 'Koramangala', -3),
    ('f0000000-0000-4000-a500-000000000012'::uuid, 'e0000000-0000-4000-a500-000000000005'::uuid, 'Learn chess openings', 'Jayanagar', -7)
) as demo(id, group_id, title, venue, day_offset)
join public.groups g on g.id = demo.group_id
left join (values
    ('Cubbon Park', 12.9763, 77.5929), ('Koramangala', 12.9352, 77.6245),
    ('Jayanagar', 12.9250, 77.5938), ('Indiranagar', 12.9784, 77.6408),
    ('Malleswaram', 13.0020, 77.5647), ('JP Nagar', 12.9063, 77.5857)
) as pin(venue, lat, lng) on pin.venue = demo.venue
on conflict (id) do nothing;

commit;
