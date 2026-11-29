import SwiftUI
import UIKit

enum Theme {
    enum Colors {
        static let brandPrimary = adaptive(0xF65858, 0xFF6B6B)
        static let brandDeep = adaptive(0x00455D, 0x7FC8E0)
        static let background = adaptive(0xFFFFFF, 0x121316)
        static let surface = adaptive(0xF7F7F7, 0x1C1D21)
        static let textPrimary = adaptive(0x1A1A1A, 0xF2F2F2)
        static let textSecondary = adaptive(0x6B6F76, 0xA0A4AB)
        static let separator = adaptive(0xE6E7EA, 0x2C2E33)
        static let success = adaptive(0x1F9D55, 0x3DDC84)
        static let warning = adaptive(0xE8A100, 0xFFC53D)
        static let danger = adaptive(0xD93025, 0xFF6B5E)
        static let onPrimary = Color.white
        static let disabledOpacity = 0.55
        static func coverGradient(for category: SkillCategory) -> [Color] {
            let tint: Color
            switch category {
            case .music, .design: tint = brandPrimary
            case .coding, .photography: tint = brandDeep
            case .cooking, .crafts: tint = warning
            case .fitness, .languages: tint = success
            case .academics, .business: tint = brandDeep
            }
            return [tint.opacity(0.2), surface]
        }

        private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
            Color(uiColor: UIColor { traits in
                let hex = traits.userInterfaceStyle == .dark ? dark : light
                return UIColor(
                    red: CGFloat((hex >> 16) & 255) / 255,
                    green: CGFloat((hex >> 8) & 255) / 255,
                    blue: CGFloat(hex & 255) / 255,
                    alpha: 1
                )
            })
        }
    }

    enum Typography {
        static let screenTitle = Font.system(.title, design: .default, weight: .bold)
        static let sectionTitle = Font.system(.title3, design: .default, weight: .semibold)
        static let cardTitle = Font.system(.headline, design: .default, weight: .semibold)
        static let body = Font.system(.callout)
        static let meta = Font.system(.footnote)
        static let date = Font.system(.caption, design: .default, weight: .semibold)
        static let dateTracking: CGFloat = 0.5
    }

    enum Spacing {
        static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12
        static let l: CGFloat = 16, xl: CGFloat = 24, xxl: CGFloat = 32
    }

    enum Radius {
        static let image: CGFloat = 12, card: CGFloat = 12, button: CGFloat = 10
    }

    enum Size {
        static let photoPreview: CGFloat = 120
        static let skeletonTitle: CGFloat = 208
        static let skeletonMeta: CGFloat = 140
        static let compactCardWidth: CGFloat = 160
        static let groupCover: CGFloat = 80
        static let avatar: CGFloat = 48
        static let unreadDot: CGFloat = 8
        static let stackAvatar: CGFloat = 28
        static let avatarRing: CGFloat = 2
        static let map: CGFloat = 160
        static let chip: CGFloat = 36
        static let compactCoverRatio: CGFloat = 4.0 / 3
        static let eventCoverRatio: CGFloat = 16.0 / 9
        static let control: CGFloat = 44, button: CGFloat = 48, border: CGFloat = 1
    }
}
