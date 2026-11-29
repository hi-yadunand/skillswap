# DESIGN.md: SkillSwap (Meetup-inspired)

Goal: a clean, white, content-first community app. Big event cards with cover images, small coral date lines, avatar stacks, one clear call to action per screen. Inspired by Meetup's layout and tone. Do not use Meetup's name, logo, icons or assets.

## Tokens (implement in Core/Theme.swift, light + dark)

| Token | Light | Dark | Use |
|---|---|---|---|
| brandPrimary | #F65858 | #FF6B6B | primary buttons, selected tab, date lines, links |
| brandDeep | #00455D | #7FC8E0 | headings, group names, dark surfaces |
| background | #FFFFFF | #121316 | screen background |
| surface | #F7F7F7 | #1C1D21 | cards on gray, input fields |
| textPrimary | #1A1A1A | #F2F2F2 | titles, body |
| textSecondary | #6B6F76 | #A0A4AB | meta lines |
| separator | #E6E7EA | #2C2E33 | hairlines, card borders |
| success | #1F9D55 | #3DDC84 | "You're going", completed |
| warning | #E8A100 | #FFC53D | waitlist, low spots |
| danger | #D93025 | #FF6B5E | cancel, report |

Use Asset Catalog color sets or `Color(light:dark:)` so every token is semantic. No hex values outside Theme.swift.

## Typography (SF, Dynamic Type)
- Screen title: 28 bold
- Section title: 20 semibold, brandDeep
- Card title: 17 semibold, 2 lines max
- Body: 16 regular
- Meta: 13 regular, textSecondary
- Date line: 12 semibold, UPPERCASE, brandPrimary, tracking +0.5. Format: `SAT, DEC 5 · 6:00 PM IST`

## Shape and spacing
- Spacing scale: 4, 8, 12, 16, 24, 32. Screen horizontal padding 16.
- Card radius 12, image radius 12, chips capsule, buttons radius 10.
- Cards: 1pt separator border, no heavy shadow (optional shadow: y2, blur 6, 6% black).
- Min touch target 44pt, buttons 48pt tall.

## Components
- **EventCard (large):** 16:9 cover image on top, date line, title, group or host line, location or "Online" with icon, bottom row: AvatarStack + "12 going" and a bookmark/share icon. Credit cost pill ("1 credit") top-right of the image. "Full" or "3 spots left" badge (warning color).
- **EventCardCompact:** 160pt wide, 4:3 image, date line, 2-line title, meta. Used in horizontal scrolls.
- **GroupCard:** square cover (80pt) left, group name (brandDeep, semibold), "128 members · Bangalore", next event line, small outlined "Join" button.
- **CategoryChip:** capsule, 36pt tall. Unselected: surface fill, textPrimary. Selected: brandPrimary fill, white text.
- **AttendeeStack:** up to 5 overlapping 28pt avatars with 2pt background-colored ring, plus "+N".
- **StickyRsvpBar:** pinned bottom, background with top hairline, left: cost ("1 credit") and spots left, right: primary button. States: Attend, Join waitlist, You're going (secondary outline, tap to cancel), Full, Event ended, Not enough credits (disabled with "How to earn credits" link).
- **PrimaryButton:** full width, brandPrimary fill, white 17 semibold text. **SecondaryButton:** outline brandPrimary.
- **EmptyState:** SF Symbol in a soft brandPrimary-tinted circle, short title, one helpful sentence, optional action button.
- **Placeholder cover:** category-based gradient with an SF Symbol (music.note, laptopcomputer, fork.knife, globe, paintpalette, figure.yoga, graduationcap, camera, briefcase, scissors). Never show a blank gray box.
- **Credit pill:** capsule with coin SF Symbol and balance; tapping opens Wallet.
- **Skeletons:** shimmer placeholders matching card sizes for every list.

## Navigation (5 tabs)
Home, Explore, My Events, Chat, Profile. Selected tab tint brandPrimary. Large titles on root screens, inline on detail screens.

## Screen layouts
- **Home:** top row greeting + credit pill. Sections (each with "See all"): Events near you (large cards), Because you want to learn X (compact horizontal), Groups you may like (GroupCards), Your upcoming events, Pending 1:1 requests.
- **Explore:** search field, segmented Events / Groups / People, horizontal CategoryChips, filter button (sheet: date, online/in person, city, credit cost, has spots, sort). List of EventCards or GroupCards.
- **Event detail:** full-width cover (collapsing header), date line, title, host row (avatar, name, rating, verified placeholder), "Going" AvatarStack row opening the attendee list, About, Details (date, duration, location with MapKit snippet or Jitsi note), group link, host reviews, report/block menu. StickyRsvpBar at bottom. Toolbar: share, add to calendar.
- **Group detail:** cover, name, members and city, organizers, Join button, About, Upcoming events, Past events, Members preview, group chat row (members only).
- **My Events:** segments Going / Hosting / Past / 1:1. Hosting shows attendee check-in and "Mark as completed".
- **Chat:** list with avatar, name, last message, time, unread dot. Thread with rounded bubbles: mine brandPrimary with white text, theirs surface with textPrimary.
- **Profile:** avatar, name, city, rating, bio, skills as chips, groups, hosted events, reviews, wallet, settings.

## Tone of copy
Friendly and short. Examples: "Learn by sharing what you know", "3 spots left", "You're going", "Not enough credits yet. Host or teach to earn more." Avoid jargon.

## Accessibility
- Contrast: coral on white is for large or bold text and icons only; use textPrimary for long text.
- Each EventCard exposes one combined VoiceOver label: "Beginner Guitar Jam, Saturday 5 PM, Cubbon Park, 12 going, 3 spots left, 1 credit".
- Respect Reduce Motion and Dynamic Type up to AX3 without clipping.

## Starter Theme.swift (Codex may refine)
```swift
import SwiftUI

enum Theme {
    enum Colors {
        static let brandPrimary = Color("BrandPrimary")   // #F65858 / #FF6B6B
        static let brandDeep    = Color("BrandDeep")      // #00455D / #7FC8E0
        static let background   = Color("Background")
        static let surface      = Color("Surface")
        static let textPrimary  = Color("TextPrimary")
        static let textSecondary = Color("TextSecondary")
        static let separator    = Color("Separator")
        static let success      = Color("Success")
        static let warning      = Color("Warning")
        static let danger       = Color("Danger")
    }
    enum Spacing {
        static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12
        static let l: CGFloat = 16, xl: CGFloat = 24, xxl: CGFloat = 32
    }
    enum Radius {
        static let card: CGFloat = 12, button: CGFloat = 10
    }
}
```
