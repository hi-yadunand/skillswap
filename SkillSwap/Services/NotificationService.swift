import Foundation
import UserNotifications

@MainActor
protocol NotificationService {
    func schedule(for event: Event) async throws
    func remove(for eventID: UUID)
}

struct SystemNotificationService: NotificationService {
    nonisolated static let preferenceKey = "SkillSwap.eventReminders"
    private let center = UNUserNotificationCenter.current()
    private let leadTimes: [TimeInterval] = [86_400, 3_600]

    func schedule(for event: Event) async throws {
        guard (UserDefaults.standard.object(forKey: Self.preferenceKey) as? Bool) ?? true else { return }
        let reminders = leadTimes.filter { event.startsAt.timeIntervalSinceNow > $0 }
        guard !reminders.isEmpty,
              try await center.requestAuthorization(options: [.alert, .sound]) else { return }

        remove(for: event.id)
        for leadTime in reminders {
            let interval = event.startsAt.timeIntervalSinceNow - leadTime
            guard interval > 0 else { continue }
            let content = UNMutableNotificationContent()
            content.title = event.title
            content.body = leadTime == 86_400 ? "Your SkillSwap event starts tomorrow." : "Your SkillSwap event starts in one hour."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            try await center.add(UNNotificationRequest(
                identifier: identifier(event.id, leadTime), content: content, trigger: trigger
            ))
        }
    }

    func remove(for eventID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: leadTimes.map { identifier(eventID, $0) })
    }

    private func identifier(_ eventID: UUID, _ leadTime: TimeInterval) -> String {
        "\(eventID.uuidString)-\(Int(leadTime))"
    }
}

final class MockNotificationService: NotificationService {
    private(set) var scheduled: Set<UUID> = []

    func schedule(for event: Event) async throws { scheduled.insert(event.id) }
    func remove(for eventID: UUID) { scheduled.remove(eventID) }
}
