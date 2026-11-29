import Foundation

enum ReportSubject {
    case person(UUID)
    case event(UUID)
    case group(UUID)

    var kind: String {
        switch self {
        case .person: "person"
        case .event: "event"
        case .group: "group"
        }
    }

    var id: UUID {
        switch self {
        case .person(let id), .event(let id), .group(let id): id
        }
    }
}
