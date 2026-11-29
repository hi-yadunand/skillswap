# SkillSwap

SkillSwap is an iPhone app for learning through groups, events, and 1:1 sessions. Members start with three time credits. They spend credits when learning is completed and earn credits by hosting or teaching.

## Run in the iOS Simulator

Use Xcode with an iPhone simulator runtime and XcodeGen. The app targets iOS 17 or later.

```sh
brew install xcodegen
xcodegen generate
open SkillSwap.xcodeproj
```

Select the **SkillSwap** scheme and an available iPhone simulator, then run. Tap **Enter Demo mode** on the welcome screen. The `--demo` launch argument opens the same offline flow. Choose at least one skill to learn and finish onboarding to reach Home.

Demo mode includes 60 skills, eight groups, 12 events, and sample 1:1 requests. Try the full Python event for the waitlist. In **My Events → Hosting**, complete the sample past event to see credits in your wallet. In **My Events → 1:1**, accept the sample incoming request or complete the past accepted session. Demo data resets when you exit Demo mode.

### Build and test

The phases were verified with Xcode 27.2 on an iPhone 17 Pro simulator running iOS 26.5. Use `xcrun simctl list devices available` to select a destination on another machine.

```sh
xcodegen generate
xcodebuild -scheme SkillSwap -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5' -derivedDataPath DerivedData build
xcodebuild -scheme SkillSwap -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5' -derivedDataPath DerivedData -parallel-testing-enabled NO test
```

The test scheme runs unit tests and a UI smoke test that completes Demo onboarding and opens an event detail.

## Connect your Supabase project

1. Create a Supabase project. In its SQL Editor run `supabase/schema.sql`, `supabase/policies.sql`, then `supabase/seed.sql`.
2. Under Storage, create public buckets named `avatars` and `covers`. The policies restrict uploads and changes to the signed-in member’s folder.
3. Under Authentication, enable the Email provider. A test project can turn off email confirmation to enter onboarding immediately. With confirmation enabled, follow the email link and return to the app to sign in.
4. Copy `Config.example.xcconfig` to `Config.xcconfig`. Fill in the project URL using the example’s slash escaping and the project’s anon or publishable key. The build reads this local file through `Build.xcconfig`.
5. Build again. Sign up or sign in with a test account to use live services.

The SQL seed includes the skill catalog and sample people, groups, and events. Run `supabase/remove-demo.sql` to remove the sample community records and keep the skill catalog. Demo mode in the app uses its own fixtures and works independently of this setup.

## Apple signing and Sign in with Apple

For a real iPhone, select your Apple Developer team in **Signing & Capabilities** for the SkillSwap target, using bundle ID `com.yadunand.skillswap`. Add the **Sign in with Apple** capability and enable the Apple provider in your Supabase project for that bundle ID. Apply capability changes after generating the Xcode project.

Device signing, the Apple provider, and live account configuration are owner setup steps. Email sign-in and Demo mode can be tested on the simulator.

## Architecture and product decisions

- SwiftUI views use observation-based state and protocol-backed services. Demo mode injects in-memory implementations. Configured mode uses the official Supabase Swift package.
- `SkillSwap/Core/Theme.swift` owns color, typography, and spacing. The date line uses the device locale and time zone, with the IST label in India.
- Event and session dates persist in UTC. Weekly availability uses the teacher’s local time zone. Sessions use whole-hour durations of one to three hours.
- An RSVP checks the current balance. Completion settles credits in a Postgres transaction. The host starts settlement after the event begins using the confirmed check-in list. A teacher completes a session after it ends.
- Group and event chat use Supabase Realtime and database access rules. Session chat is restricted to its two participants. Unread markers are stored on the device.
- Event reminders use system permission and are scheduled on the device. The **Nearest** sort uses venue distance from the member’s city center and falls back to city-based ordering.
- An account deletion request is recorded in `account_deletion_requests` for the operator to review and fulfill.

## Live acceptance checks

Use two test accounts in your configured project. Create a group and event, join and RSVP from the second account, exchange a message, and complete the event as host. Confirm the wallet changes exactly once. Fill an event, cancel one RSVP, and verify the first waitlisted member is promoted. Verify that a third account cannot see private group or event chat or edit a member’s credits. Repeat the booking and completion checks for a 1:1 session.

The simulator suite and synthetic local PostgreSQL checks cover the app and core database flows. Performing these checks against the configured project verifies its Auth, Storage, and Realtime setup.

## Outside v1

Remote push notifications, phone verification, paid events, credit top-ups, recurring events, in-app video, and Android.
