import Foundation

struct SessionDraft {
    let id = UUID()
    var skillID: Int?
    var mode = Event.Mode.online
    var scheduledAt: Date?
    var durationMinutes = 60

    var cost: Int? { CreditRules.sessionCost(durationMinutes: durationMinutes) }
}
