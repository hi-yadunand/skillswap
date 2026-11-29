import SwiftUI

struct AvailabilityEditor: View {
    @Binding var windows: [Availability]
    @State private var weekday = 1
    @State private var start = Date.now
    @State private var end = Date.now.addingTimeInterval(3600)

    var body: some View {
        Section("Weekly availability") {
            ForEach(Array(windows.enumerated()), id: \.offset) { index, window in
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("\(dayName(window.weekday)) · \(timeLabel(window.startMinute))–\(timeLabel(window.endMinute))")
                    Button("Remove interval", role: .destructive) { windows.remove(at: index) }
                }
            }
            Picker("Day", selection: $weekday) {
                ForEach(0..<7) { day in Text(dayName(day)).tag(day) }
            }
            DatePicker("From", selection: $start, displayedComponents: .hourAndMinute)
            DatePicker("Until", selection: $end, displayedComponents: .hourAndMinute)
            Button("Add interval") { windows.append(candidate) }
                .disabled(!candidate.isValid || windows.contains(where: overlaps))
        }
    }

    private var candidate: Availability {
        Availability(weekday: weekday, startMinute: minute(of: start), endMinute: minute(of: end))
    }

    private func overlaps(_ window: Availability) -> Bool {
        window.weekday == weekday && window.startMinute < candidate.endMinute && window.endMinute > candidate.startMinute
    }

    private func dayName(_ index: Int) -> String { Calendar.current.weekdaySymbols[index] }

    private func minute(of time: Date) -> Int {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    private func timeLabel(_ minutes: Int) -> String {
        DateComponentsFormatter.localizedString(
            from: DateComponents(hour: minutes / 60, minute: minutes % 60), unitsStyle: .positional
        ) ?? ""
    }
}
