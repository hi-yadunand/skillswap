import Foundation

enum DateLine {
    static func format(
        _ date: Date,
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEEMMMd")
        let day = formatter.string(from: date)
        formatter.setLocalizedDateFormatFromTemplate("jm")
        let time = formatter.string(from: date).replacingOccurrences(of: "\u{202F}", with: " ")
        let zone = timeZone.identifier == "Asia/Kolkata" || timeZone.identifier == "Asia/Calcutta"
            ? "IST"
            : timeZone.abbreviation(for: date) ?? timeZone.identifier
        return "\(day) · \(time) \(zone)".uppercased(with: locale)
    }
}
