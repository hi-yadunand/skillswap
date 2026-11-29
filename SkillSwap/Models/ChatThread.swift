import Foundation

struct ChatThread: Hashable, Identifiable {
    enum Kind: String, Hashable {
        case group, event, session
        var column: String { rawValue + "_id" }
        var icon: String {
            switch self {
            case .group: "person.2"
            case .event: "calendar"
            case .session: "person.crop.circle"
            }
        }
    }

    let kind: Kind
    let subjectID: UUID
    let title: String

    var id: String { "\(kind.rawValue)-\(subjectID.uuidString)" }
}
