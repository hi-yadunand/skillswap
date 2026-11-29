# Setup Checklist (human steps)

## Before starting Codex
- [ ] Mac with Xcode installed and opened once (accept the license)
- [ ] `xcode-select -p` points to Xcode.app
- [ ] An iOS Simulator runtime installed (Xcode > Settings > Components)
- [ ] Homebrew installed (`brew --version`)
- [ ] Empty folder created, e.g. `~/Projects/SkillSwap`
- [ ] This kit copied into it: `AGENTS.md`, `SkillSwap-Codex-Prompt.md`, `DESIGN.md`, `SETUP-CHECKLIST.md`, `START-PROMPT.md`, `.gitignore`, `Config.example.xcconfig`
- [ ] `git init` done (Codex will also check)
- [ ] Codex started from inside that folder with Full access

## Supabase (after Codex writes the SQL files, around Phase 1-2)
- [ ] Create a free project at supabase.com
- [ ] SQL Editor: run `supabase/schema.sql`, then `policies.sql`, then `seed.sql`
- [ ] Authentication > Providers: enable Email. Enable Apple later (needs Apple Developer account)
- [ ] For quick testing, turn off "Confirm email" in Auth settings
- [ ] Storage: create public buckets named `avatars` and `covers`
- [ ] Copy Project URL and anon key
- [ ] `cp Config.example.xcconfig Config.xcconfig` and paste the values

## Apple (only for real iPhone or Sign in with Apple)
- [ ] Xcode > Signing & Capabilities: select your Team
- [ ] Add the Sign in with Apple capability
- [ ] Trust the developer profile on the iPhone (Settings > General > VPN & Device Management)

## After each phase
- [ ] Run the app in the Simulator (Demo mode works without Supabase) and click through the new screens
- [ ] Compare against DESIGN.md: coral date lines, event cards, sticky RSVP bar, chips
- [ ] If something breaks, paste the exact error back to Codex

## Optional: faster first version
- [ ] Tell Codex to stop after Phase 4 to get Home, Explore, event and group pages, and RSVP working first

## Final checks
- [ ] Create two test accounts: one hosts an event, the other RSVPs, chats, then host completes it and credits move exactly once
- [ ] Test waitlist: fill an event to capacity, cancel one RSVP, check the waitlisted user is promoted
- [ ] Try to break it: edit credits from another user, read a group chat you didn't join (should fail)
- [ ] Full event shows waitlist, host cannot RSVP to own event, insufficient credits disables Attend
- [ ] In-person events show the safety banner
- [ ] Dark mode and large text look fine
