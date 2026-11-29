# SkillSwap implementation plan

## Product understanding

SkillSwap is a native SwiftUI app for iPhones running iOS 17 or later.
Students and young professionals in India can join local or online skill groups and discover events.
Members host events, RSVP, join waitlists, and book 1:1 learning sessions.
Time credits pay hosts and teachers for completed learning, and new members start with three credits.
Seeded mock services support Demo mode from Phase 1, and live services use Supabase when configured.

## Current phase

Phases 1 through 6 build without warnings. All 14 tests pass on the iPhone 17 Pro simulator. Phase 6 adds group and event chat, unread indicators, reports and blocking, reviews, and access checks. The local PostgreSQL harness also verifies chat membership, blocking, report privacy, and review eligibility. Phase 7 adds 1:1 sessions, settings, polish, and setup documentation. Live Auth, Storage, and Realtime delivery still require the owner's Supabase project.

## Environment

- Xcode 27.2 (27B52), selected at `/Applications/Xcode.app/Contents/Developer`.
- Apple Swift 6.4.2, building the app in Swift 5 language mode.
- Homebrew 6.0.14. Installed XcodeGen 2.49.0 with Homebrew.
- Available iOS runtimes are 26.4, 26.5, and 27.2. The iPhone 18 Pro on iOS 27.2 built the app but stalled during first-boot migration. Use the iPhone 17 Pro on iOS 26.5, which passed the Phase 1 tests.

## Phases

1. Generate the iOS project with XcodeGen. Add the Supabase package, app structure, theme, configuration, auth, profile creation, and seeded Demo mode.
2. Build onboarding, teach and learn skills, interests, availability, photo upload, and Supabase seed data.
3. Build Home and Explore for events, groups, and people. Add cards, filters, and recommendation RPCs.
4. Build event and group details, group membership, RSVP and waitlist flows, calendar integration, maps, and local notifications.
5. Add group and event creation, My Events, host completion, credit settlement, and the wallet.
6. Add realtime group and event chat, reporting and blocking, the in-person safety banner, and reviews.
7. Add 1:1 sessions, polish loading, empty and error states, verify dark mode and accessibility, finish tests, and write the README.

After each phase, regenerate the project, build and test on an available iPhone simulator, fix errors and warnings, update this plan, and commit.

## Risks

- RLS and column grants must protect phone numbers and server-managed profile fields even when authenticated users share a database role.
- Credit settlement must handle concurrent calls, retries, and insufficient balances at completion without double debits or duplicate host payments.
- RSVP capacity and FIFO promotion need transactional updates so simultaneous booking and cancellation preserve order and counts.
- Realtime subscriptions and writes must enforce membership, active RSVP, host, and session participant rules, including when access changes.
- Live Sign in with Apple requires Apple Developer enrollment, signing, and provider configuration. Demo mode must remain usable while these are pending.

## Assumptions

- Bangalore examples and an India-focused skill catalog are suitable for seed data. Store timestamps in UTC and display dates in the user's locale and time zone. Test the specified IST date line.
- Supabase project creation, dashboard SQL execution, auth providers, Storage buckets, and Apple signing are manual setup steps. The README will document them.

## Decisions

- Apply `AGENTS.md` first, then `SkillSwap-Codex-Prompt.md`, then `DESIGN.md`.
- Support `--demo` and an in-app Demo mode entry when live configuration is missing. Seed groups and events in Phase 1 and extend the mock flows alongside each feature.
- Keep colors, type, and spacing in `Core/Theme.swift`, including coral `#F65858`, deep teal `#00455D`, and semantic dark variants. Use the uppercase event date format `SAT, DEC 5 · 6:00 PM IST`.
- Keep `Config.xcconfig` local and commit `Config.example.xcconfig`. Use the Supabase anon key in the app.
- Use `supabase-swift` for live access and protocol-backed mocks for demos and previews.
- Skip App Intents metadata extraction for the app and test targets. SkillSwap actions run inside the app.
- Store recurring availability as local weekday and time intervals alongside the member's time zone. Convert booked dates to UTC for persistence.
- Apply onboarding profile, skills, availability, interests, and group memberships together in one RPC. Demo mode keeps these preferences in the active session.
- Sort Explore's Nearest results by the member's city, then online availability and start time. This gives members useful ordering before any map interaction.
- Close RSVP changes at the start time. Keep credits available until settlement and promote the longest-waiting attendee when a place opens.
- Schedule local reminders for going RSVPs. Refresh on foreground entry so a promotion can schedule reminders on the device.
- Give each creation draft a stable ID so publishing can be retried. For host completion, check in confirmed attendees, record unpaid attendance, and settle credits within one Postgres transaction.
- Use project-local pglast and PGlite under ignored `DerivedData` for SQL syntax and behavior checks with synthetic Auth and Storage schemas. The app's only direct third-party dependency is `supabase-swift`.
- Apply thread membership and block checks to message reads and writes. Keep unread timestamps on the current device. Preserve event and group participation records when someone blocks an organizer so the member can still cancel or leave.
