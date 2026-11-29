# AGENTS.md: SkillSwap iOS

Standing rules for every task in this repo. Read fully before acting.

## Project
SkillSwap is a native iOS app (SwiftUI, iOS 17+, iPhone only) with a Meetup-inspired experience: groups, events, RSVPs and 1:1 sessions, paid in time credits. Backend is Supabase. The full spec is in `SkillSwap-Codex-Prompt.md` and the design system is in `DESIGN.md`. Never use the real Meetup name, logo, or assets.

## Boundaries
- Work only inside this repository directory. Never touch parent, home, or system paths.
- No destructive commands outside the repo. Never use `sudo`. Never `rm -rf` anything except build output inside this repo (`build/`, `DerivedData` for this project).
- Never commit secrets. `Config.xcconfig` is gitignored. Only `Config.example.xcconfig` is committed.
- Never print or log API keys or tokens.
- Do not add third-party packages beyond `supabase-swift` without noting the reason in `PLAN.md`.

## Workflow
1. Plan briefly, then implement phase by phase in the order given in the spec.
2. After each phase: run `xcodegen generate`, then build with `xcodebuild`, fix all errors and warnings, run tests, then `git commit` with a message like `Phase 2: onboarding and skill selection`.
3. Never leave the build broken at a commit.
4. Keep `PLAN.md` updated: current phase, decisions, open issues.
5. If a command fails, read the error, fix the cause, retry. Do not repeat the same failing command more than twice without changing something.
6. Do not stop between phases to ask for permission.

## Code standards
- Swift 5.9+, SwiftUI, `@Observable`, async/await. MVVM.
- No force unwraps (`!`), no `try!`, no `fatalError` in production paths.
- Typed `AppError` for all failures, with user-friendly messages shown in alerts.
- Every service is a protocol with a live and a mock implementation. Previews use mocks.
- Files under about 300 lines. One main type per file.
- Use semantic colors and system fonts. Support Dynamic Type, light and dark mode.
- Every interactive element has an accessibility label.
- Dates: store UTC, display in the user's locale.

## Security rules (non-negotiable)
- Credits are changed only by Postgres functions (`complete_event`, `complete_session`). The client never writes to `credits`, `avg_rating`, `is_verified`, or `credit_transactions`.
- RLS enabled on every table. Test policies mentally against: another user reading my phone number, editing my credits, reading a group or event chat I'm not part of, RSVPing on someone else's behalf, inserting a message into a session I'm not in.
- Phone numbers are never shown in the UI or returned to other users.
- `complete_event` and `complete_session` must be idempotent: calling them twice must not move credits twice.
- Group and event chats are readable only by group members, or by users with an active RSVP and the host.
- Use the anon key in the app only. Never include a service-role key anywhere in the repo.

## Testing
- Unit tests for: credit cost and host earnings, waitlist promotion helpers, recommendation ranking helpers, date line formatting (IST), availability slot generation, capacity and spots-left labels.
- Run: `xcodebuild -scheme SkillSwap -destination 'platform=iOS Simulator,name=<available iPhone>' test`
- If the named simulator doesn't exist, pick one from `xcrun simctl list devices available`.

## Definition of done (per phase)
- Builds with zero errors and zero warnings.
- Tests pass.
- Committed.
- `PLAN.md` updated.

## Out of scope for v1 (leave as documented TODO)
Remote push notifications, phone verification flow, real-money paid events, credit top-ups, recurring events, in-app video, Android.

## Things only the human can do (don't attempt)
Creating the Supabase project, running SQL in the dashboard, enabling auth providers, creating the Storage buckets (`avatars`, `covers`), Apple Developer signing. Document these in README.md and keep the app usable without them via mocks.

## Design
Follow `DESIGN.md`. Meetup-inspired: white, content-first, coral red (#F65858) accent, deep teal (#00455D) headings, large event cards with cover images, uppercase coral date lines, avatar stacks, sticky RSVP bar. All tokens live in `Core/Theme.swift`; never hardcode colors, fonts or spacing in views. Never use the real Meetup name, logo or assets.

## Demo mode
The app must run end to end with mock services and seeded demo groups and events when Supabase is not configured. Keep mocks in sync with the live service protocols.

## Product rules to never break
- RSVP is rejected for the host, for duplicates, for ended or cancelled events, and when credits are below the cost.
- When an attending user cancels, the earliest waitlisted user is promoted to going.
- Credits settle only in `complete_event` / `complete_session`, exactly once.
- In-person events always show the safety banner "Meet in a public place and tell a friend."
