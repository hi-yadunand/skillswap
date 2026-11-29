You are a senior iOS engineer. Build a complete, working iOS app called "SkillSwap" from scratch in the current empty directory. The app has a Meetup-style experience: groups, events, RSVPs and attendee lists, built around skill sharing paid in time credits. Work autonomously. Do not stop to ask questions unless you are blocked. Make reasonable decisions and note them in PLAN.md and README.md.

## SAFETY RULES (full access is granted, so follow these strictly)
- Only create, edit, or delete files inside this project directory.
- Never run destructive commands outside the project (no rm -rf on parent or home paths, no system config changes, no sudo).
- Never commit secrets. Keys go in Config.xcconfig (gitignored). Commit Config.example.xcconfig instead.
- Run `git init` if needed and commit after each phase with a clear message.
- Do not use the real Meetup name, logo, icons or any copied assets. The design is Meetup-INSPIRED only.

## PRODUCT
SkillSwap is a community app where people join skill groups, host and attend skill meetups (events), and 1:1 learning sessions, paid in time credits instead of money.
- Attending a meetup costs 1 credit. The host earns 1 credit per attendee who attended (capped by capacity).
- A 1:1 session (teacher and learner) costs the learner 1 credit per hour and pays the teacher 1 credit per hour.
- New users start with 3 credits.
- Target users: students and young professionals in India. Launch one college or neighborhood at a time. Currency of the app is credits only, no real money in v1.

Examples of groups: "Bangalore Guitar Circle", "Python for Beginners, Koramangala", "Spoken English Practice Club", "Weekend Chess Meetup".
Examples of events: "Beginner Guitar Jam, Sat 5 PM, Cubbon Park", "Intro to Figma (online), Sun 7 PM".

## TECH STACK
- Native iOS, Swift 5.9+, SwiftUI, minimum iOS 17, iPhone only.
- MVVM with @Observable, Swift Concurrency (async/await). No Combine unless needed.
- Backend: Supabase (Postgres, Auth, Realtime, Storage) via the official `supabase-swift` package (SPM).
- Project generation: XcodeGen (project.yml). `brew install xcodegen` if missing. Generate SkillSwap.xcodeproj.
- Auth: email + password, and Sign in with Apple.
- Online events and 1:1 sessions: generate Jitsi links `https://meet.jit.si/SkillSwap-<uuid>`. Do not build video.
- Chat: Supabase Realtime. One thread per group and one per event.
- Maps: MapKit for in-person event location (address text plus a pin; geocode with CLGeocoder, store lat/lng).
- Calendar: "Add to calendar" using EventKit (EventKitUI add-only, no full calendar access needed).
- Local notifications for events you RSVP'd to (UNUserNotificationCenter): 1 day before and 1 hour before. Remote push is a documented TODO.
- Bundle ID: com.yadunand.skillswap. Display name: SkillSwap.

## FOLDER STRUCTURE
```
SkillSwap/
  App/ (SkillSwapApp.swift, RootView.swift, AppState.swift)
  Core/ (SupabaseClient.swift, Config.swift, Theme.swift, Extensions/)
  Models/ (Profile, Skill, UserSkill, Group, GroupMember, Event, Rsvp, Session, CreditTransaction, Review, Message)
  Services/ (AuthService, ProfileService, SkillService, GroupService, EventService, RsvpService, SessionService, CreditService, ChatService, ReviewService, NotificationService, CalendarService)
  Features/ (Onboarding, Home, Explore, EventDetail, GroupDetail, CreateEvent, CreateGroup, MyEvents, Chat, Wallet, Profile, Sessions, Settings)
  Components/ (EventCard, EventCardCompact, GroupCard, CategoryChip, AttendeeStack, RatingStars, AvatarView, EmptyState, PrimaryButton, StickyRsvpBar, LoadingView)
supabase/ (schema.sql, seed.sql, policies.sql)
SkillSwapTests/
PLAN.md
README.md
```

## DATABASE (supabase/schema.sql, runnable in the Supabase SQL editor)
Tables:
- profiles(id uuid PK references auth.users, name, phone, photo_url, city, bio, is_verified bool default false, credits int default 3, avg_rating numeric(2,1) default 0, review_count int default 0, created_at)
- skills(id serial PK, name unique, category)
- user_skills(id, user_id, skill_id, type CHECK in ('teach','learn'), level CHECK in ('beginner','intermediate','advanced'), UNIQUE(user_id, skill_id, type))
- availability(id, user_id, day_of_week 0-6, start_time, end_time)
- groups(id uuid PK, name, description, skill_id, category, city, cover_url, is_online bool, created_by, member_count int default 0, created_at)
- group_members(group_id, user_id, role CHECK in ('member','organizer'), joined_at, PK(group_id, user_id))
- events(id uuid PK, group_id nullable, host_id, skill_id, title, description, cover_url, mode CHECK in ('online','in_person'), venue_name, address, lat, lng, meeting_link, starts_at timestamptz, duration_min int default 60, capacity int default 10, credit_cost int default 1, attendee_count int default 0, status CHECK in ('scheduled','completed','cancelled') default 'scheduled', created_at)
- rsvps(event_id, user_id, status CHECK in ('going','waitlist','cancelled','attended'), created_at, PK(event_id, user_id))
- sessions(id uuid PK, teacher_id, learner_id, skill_id, mode CHECK in ('online','in_person'), scheduled_at, duration_min default 60, status CHECK in ('requested','accepted','declined','completed','cancelled'), meeting_link, created_at)  -- 1:1 learning
- credit_transactions(id, user_id, event_id nullable, session_id nullable, amount int, reason, created_at)
- reviews(id, event_id nullable, session_id nullable, reviewer_id, reviewee_id, rating 1-5, comment, created_at, unique per (event_or_session, reviewer))
- messages(id, group_id nullable, event_id nullable, session_id nullable, sender_id, body, created_at) with a CHECK that exactly one of group_id, event_id, session_id is set
- reports(id, reporter_id, reported_id nullable, event_id nullable, group_id nullable, reason, created_at)
- blocks(blocker_id, blocked_id, PK both)

Server-side functions (Postgres, called via supabase.rpc). Credits must NEVER be changed from the client directly:
- handle_new_user trigger: create the profile on signup.
- create_group(...), join_group(group_id), leave_group(group_id): maintain member_count; the creator becomes organizer.
- create_event(...): host must be an organizer of the group if group_id is set. Validate starts_at in the future and capacity between 2 and 100.
- rsvp_event(event_id): fails if the user is the host, event is not scheduled, user already has an active RSVP, or credits < credit_cost. If attendee_count < capacity set status 'going' and increment; otherwise set 'waitlist'. Credits are only deducted at completion (not reserved), but reject the RSVP if the balance is below the cost.
- cancel_rsvp(event_id): allowed before starts_at; if a waitlisted user exists, promote the earliest one to 'going'.
- complete_event(event_id): host only, after starts_at; marks 'going' RSVPs as 'attended'; for each attendee with enough credits, deducts credit_cost and writes a credit_transactions row; credits the host with the total; writes a host transaction row. Idempotent (calling twice changes nothing). Attendees who cannot pay are marked attended but unpaid and logged.
- cancel_event(event_id): host only, before start; notifies via status change; no credits move.
- request_session / respond_to_session / complete_session / cancel_session: as 1:1 flow (learner pays 1 credit per hour on completion, idempotent, can't book yourself, insufficient credit fails).
- submit_review(event_or_session, rating, comment): only after completion and only if you attended or took part; one review per person; recalculates the reviewee's avg_rating and review_count.
- get_recommended_events(): ranked by (1) matches skills I want to learn, (2) same city or online, (3) upcoming soonest, (4) host rating, (5) groups I belong to. Exclude blocked hosts and full events from the top results.
- get_recommended_groups(): ranked by skills I want or teach, then city, then size.

Row Level Security (supabase/policies.sql): enable RLS on every table.
- profiles: authenticated users read name, photo, city, bio, avg_rating, review_count. Phone is readable by the owner only. Users update only their own row and never credits, avg_rating, is_verified.
- groups, events: authenticated read. Writes only through the functions or by organizer/host.
- group_members, rsvps: read allowed for members of the group / attendees of the event (needed for attendee lists). Writes only through functions.
- messages: group messages readable and writable only by group members. Event messages only by users with an active RSVP (going, waitlist, attended) or the host. Session messages only by the two participants.
- credit_transactions: owner read only, no client writes.
- reviews: public read, writes only through submit_review.
- Test mentally: another user reading my phone, editing my credits, reading a group chat I'm not in, RSVPing for someone else.

Seed (supabase/seed.sql): about 60 skills across Music, Coding, Cooking, Languages, Design, Fitness, Academics, Photography, Business, Crafts (include Guitar, Python, Excel, Spoken English, Hindi, Kannada, Figma, Yoga, Chess, Photography, Public Speaking, Math Tutoring). Also seed 8 demo groups and 12 demo events (some past, some upcoming, a mix of online and in_person, Bangalore localities) using placeholder demo users, clearly marked as demo data and removable with one script.

## DESIGN: MEETUP-INSPIRED THEME
Overall feel: clean, white, content-first, community-oriented. Big event cards with a cover image, bold titles, small coral-red date lines, avatar stacks, and one clear call to action.

Design tokens (put in Core/Theme.swift, with semantic light and dark variants):
- Primary (coral red): #F65858. Used for primary buttons, selected tab, links, date labels.
- Deep teal for headings and dark surfaces: #00455D.
- Background: white (light) / near-black (#121316, dark). Secondary background: #F7F7F7 / #1C1D21.
- Text: primary #1A1A1A / #F2F2F2, secondary #6B6F76 / #A0A4AB.
- Separators 1pt hairlines, no heavy shadows. Cards use 12pt corner radius, 1pt border or very light shadow.
- Fonts: system SF. Large title 28 bold, section title 20 semibold, card title 17 semibold, meta 13 regular. Dynamic Type everywhere.
- Event date line style: uppercase, small, coral, e.g. "SAT, DEC 5 · 6:00 PM IST".
- Buttons: full-width pill-less rounded rectangles (10pt radius), coral fill for primary, outline for secondary. Min height 48pt.
- Category chips: horizontal scroll, rounded capsule, selected = coral fill with white text.
- Empty images show a soft colored gradient with the skill's category icon (SF Symbols), never a blank box.

Tab bar (5 tabs): Home, Explore, My Events, Chat, Profile.

## SCREENS AND BEHAVIOR
1. Auth: welcome (hero text "Learn by sharing what you know"), sign up, log in, Sign in with Apple.
2. Onboarding: name, city, photo (PhotosPicker, upload to Storage bucket "avatars"), pick skills to teach with level, pick skills to learn, pick interest categories, then "Join your first groups" suggestions. Must pick at least one learn skill.
3. Home: greeting and credit pill at the top. Sections: "Events near you" (large EventCards), "Because you want to learn Guitar" (horizontal EventCardCompact), "Groups you may like" (GroupCards with Join), "Your upcoming events", "Pending 1:1 requests". Pull to refresh.
4. Explore: search bar (events, groups, skills, people). Segmented: Events / Groups / People. Filters: category chips, date (today, this weekend, next 7 days, custom), online / in person, city, credit cost, "has spots". Sort: soonest, nearest, top rated.
5. Event detail: cover image, title, date line, host row (avatar, name, rating, verified placeholder), group link, "Details", map snippet for in-person or Jitsi note for online, attendee AvatarStack with "12 going", spots left, waitlist note, reviews of host. Sticky bottom bar: price "1 credit" and button "Attend" / "Join waitlist" / "You're going (Cancel)" / "Full". Share button and "Add to calendar". Menu: Report, Block host.
6. Group detail: cover, name, member count, city, organizer(s), About, upcoming events list, past events, members preview, "Join group" / "Joined" button, group chat entry for members.
7. Create Event (organizers and any user for standalone events): title, skill, description, cover photo, date and time, duration, mode, venue/address (geocoded) or online, capacity, credit cost (1 default, max 3 in v1), attach to one of my groups optional. Preview before publishing.
8. Create Group: name, skill, description, city, online toggle, cover photo.
9. My Events: segments Going / Hosting / Past. Hosts see "Mark as completed" after the start time, with an attendee list and a check-in toggle per person. Waitlisted events show their queue position.
10. Chat tab: list of group and event chats with last message, unread dot. Chat thread screen with realtime bubbles. Event chats unlock after RSVP. Never expose phone numbers anywhere.
11. Profile: avatar, name, city, bio, rating, skills taught and wanted, groups, hosted events, reviews. Credit wallet and transaction history live here (Wallet sub-screen with a "how credits work" explainer). Edit profile, availability, notification settings, blocked users, log out, delete account request.
12. 1:1 Sessions: from a person's profile "Request 1:1 session" (pick skill, mode, time within their availability, show cost and balance). Requests, accept/decline, join link, complete, and rate live under My Events as a "1:1" segment.
13. Rate event: 1-5 stars and comment after completion, for attendees to rate the host.
Safety: for in-person events show a persistent banner "Meet in a public place and tell a friend." Verified badge is a placeholder (flow is a TODO).

## ENGINEERING REQUIREMENTS
- Config.xcconfig holds SUPABASE_URL and SUPABASE_ANON_KEY via Info.plist. If missing, show a clear setup screen.
- Services are protocols with live and mock implementations. SwiftUI previews and the whole app must work with mocks and no backend (add a "Demo mode" launch flag).
- Unit tests for: credit cost and host earnings calculation, waitlist promotion logic (client helpers), recommendation ranking helpers, date line formatting (incl. IST), availability slot generation, capacity and "spots left" labels.
- No force unwraps. Typed AppError everywhere. Friendly alerts for every network failure.
- Image loading with AsyncImage plus caching placeholder; skeleton loaders on lists.
- Accessibility labels on all interactive elements, Dynamic Type, VoiceOver-friendly event cards (one combined label).
- Files under about 300 lines each.

## PHASES (complete in order, build and commit after each)
- Phase 1: XcodeGen, Supabase package, Theme (Meetup-inspired tokens), Config, folder structure, auth flow, profile creation, mock services and Demo mode. Builds and launches.
- Phase 2: Onboarding, skills, interests, availability, photo upload, seed data.
- Phase 3: Home and Explore (events, groups, people), EventCard, GroupCard, filters, recommendations RPCs.
- Phase 4: Event detail, group detail, join group, RSVP, waitlist, calendar, map, local notifications.
- Phase 5: Create group, create event, My Events, host completion and credit settlement, wallet.
- Phase 6: Group and event chat (realtime), report and block, safety banner, reviews.
- Phase 7: 1:1 sessions, polish, empty and error states, dark mode, accessibility, tests, README.

## BUILD AND VERIFY
After each phase run:
```
xcodegen generate
xcodebuild -scheme SkillSwap -destination 'platform=iOS Simulator,name=iPhone 15' build
```
Fix all errors and warnings before moving on. At the end run the unit tests and make sure they pass. If the simulator name is unavailable, use `xcrun simctl list devices available` and pick an iPhone.

## FINAL DELIVERABLES
- A building, launching app in the iOS Simulator that works fully in Demo mode and with Supabase when configured.
- README.md: setup (create Supabase project, run schema.sql, policies.sql, seed.sql, fill Config.xcconfig, enable Email and Apple providers, create public Storage buckets "avatars" and "covers"), how to run, architecture, design decisions, TODO list (remote push, phone verification, paid events, credit top-ups, recurring events, Android).
- A final summary of what was built, what is mocked, and what I must do manually (Supabase setup, Apple Developer signing for a real device).

Start now with Phase 1.
