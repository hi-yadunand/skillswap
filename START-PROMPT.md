Read these files completely and carefully before doing anything else:

1. AGENTS.md (your standing rules for this repo)
2. SkillSwap-Codex-Prompt.md (the full product and build spec: Meetup-style groups, events, RSVPs, 1:1 sessions, credits)
3. DESIGN.md (the Meetup-inspired design system: tokens, components, screen layouts)
4. SETUP-CHECKLIST.md (what I do manually, so you don't try to do it)

Do not skim. After reading, do this in order:

1. Write PLAN.md containing: your understanding of the product in 5 lines, the phase list, the risks you see (RLS policies, credit settlement and idempotency, waitlist promotion, realtime chat access rules, Sign in with Apple needing a paid team), and any assumptions you are making. Do not wait for my approval. Continue right after writing it.
2. Check the environment and record it in PLAN.md: `xcodebuild -version`, `swift --version`, `brew --version`, `xcodegen --version`, and the simulators from `xcrun simctl list devices available`. Install XcodeGen with brew if missing. If Xcode is missing or the command line tools are not selected, stop and tell me exactly what to run.
3. Begin Phase 1 and follow the phase order in the spec. Build and commit after every phase.

Build order priorities:
- The app must work fully in Demo mode (mock services, seeded demo groups and events) from Phase 1 onward, so I can click through every screen in the Simulator before Supabase is set up.
- Put every color, font and spacing value in Core/Theme.swift using the tokens in DESIGN.md. Never hardcode them in views.
- Do not use the real Meetup name, logo or assets anywhere.

Priority of instructions if they conflict: AGENTS.md, then SkillSwap-Codex-Prompt.md, then DESIGN.md. If two parts of the spec conflict, pick the safer option, note it in PLAN.md under "Decisions", and keep going. Only stop and ask me if you are truly blocked.
