enum CreditRules {
    static func eventEarnings(paidAttendees: Int, capacity: Int, cost: Int) -> Int {
        min(max(0, paidAttendees), max(0, capacity)) * max(0, cost)
    }
}
