import CryptoKit
import Foundation
import Supabase

@MainActor
protocol EventManagementService {
    func createGroup(_ draft: GroupDraft, ownerID: UUID) async throws -> UUID
    func createEvent(_ draft: EventDraft, ownerID: UUID) async throws -> UUID
    func completeEvent(id: UUID, checkedIn: Set<UUID>) async throws
    func cancelEvent(id: UUID) async throws
    func creditHistory() async throws -> [CreditTransaction]
}

struct LiveEventManagementService: EventManagementService {
    let client: SupabaseClient

    func createGroup(_ draft: GroupDraft, ownerID: UUID) async throws -> UUID {
        let cover = try await upload(draft.photo, ownerID: ownerID)
        return try await client.rpc("create_group", params: Payload(
            p_values: GroupValues(
                id: draft.id, name: draft.name, description: draft.description, skill_id: draft.skillID,
                city: draft.city, is_online: draft.isOnline, cover_url: cover
            )
        )).execute().value
    }

    func createEvent(_ draft: EventDraft, ownerID: UUID) async throws -> UUID {
        let cover = try await upload(draft.photo, ownerID: ownerID)
        return try await client.rpc("create_event", params: Payload(
            p_values: EventValues(
                id: draft.id, title: draft.title, description: draft.description, skill_id: draft.skillID, group_id: draft.groupID,
                starts_at: ISO8601DateFormatter().string(from: draft.startsAt), duration_min: draft.durationMinutes,
                mode: draft.mode.rawValue, venue_name: draft.venue, address: draft.address,
                lat: draft.coordinate?.latitude, lng: draft.coordinate?.longitude,
                capacity: draft.capacity, credit_cost: draft.creditCost, cover_url: cover
            )
        )).execute().value
    }

    func completeEvent(id: UUID, checkedIn: Set<UUID>) async throws {
        try await client.rpc("complete_event", params: Complete(p_event_id: id, p_attendee_ids: Array(checkedIn))).execute()
    }

    func cancelEvent(id: UUID) async throws {
        try await client.rpc("cancel_event", params: ["p_event_id": id]).execute()
    }

    func creditHistory() async throws -> [CreditTransaction] {
        try await client.from("credit_transactions").select().order("created_at", ascending: false).execute().value
    }

    private func upload(_ data: Data?, ownerID: UUID) async throws -> URL? {
        guard let data else { return nil }
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        let path = "\(ownerID.uuidString.lowercased())/\(digest).jpg"
        let bucket = client.storage.from("covers")
        try await bucket.upload(path, data: data, options: FileOptions(contentType: "image/jpeg", upsert: true))
        return try bucket.getPublicURL(path: path)
    }

    private struct Payload<Values: Encodable>: Encodable { let p_values: Values }

    private struct GroupValues: Encodable {
        let id: UUID
        let name: String
        let description: String
        let skill_id: Int?
        let city: String
        let is_online: Bool
        let cover_url: URL?
    }

    private struct EventValues: Encodable {
        let id: UUID
        let title: String
        let description: String
        let skill_id: Int?
        let group_id: UUID?
        let starts_at: String
        let duration_min: Int
        let mode: String
        let venue_name: String
        let address: String
        let lat: Double?
        let lng: Double?
        let capacity: Int
        let credit_cost: Int
        let cover_url: URL?
    }

    private struct Complete: Encodable {
        let p_event_id: UUID
        let p_attendee_ids: [UUID]
    }
}
