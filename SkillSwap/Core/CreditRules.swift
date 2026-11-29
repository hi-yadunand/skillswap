enum CreditRules {
    static func sessionCost(durationMinutes: Int) -> Int? {
        guard (60...180).contains(durationMinutes), durationMinutes.isMultiple(of: 60) else { return nil }
        return durationMinutes / 60
    }

    static func eventEarnings(paidAttendees: Int, capacity: Int, cost: Int) -> Int {
        min(max(0, paidAttendees), max(0, capacity)) * max(0, cost)
    }
}
