import Foundation

struct GroupDraft {
    let id = UUID()
    var name = ""
    var description = ""
    var skillID: Int?
    var city = ""
    var photo: Data?
    var isOnline = false

    var isValid: Bool {
        skillID != nil && (1...120).contains(name.trimmed.count) && (1...120).contains(city.trimmed.count)
            && !description.trimmed.isEmpty
    }
}
