import Foundation
import Supabase

@MainActor
protocol RsvpService {
    func entries() async throws -> [Rsvp]
    func attend(eventID: UUID) async throws
    func cancel(eventID: UUID) async throws
    func attendees(eventID: UUID) async throws -> [Participant]
}

struct LiveRsvpService: RsvpService {
    let client: SupabaseClient

    func entries() async throws -> [Rsvp] {
        try await client.rpc("my_rsvps").execute().value
    }

    func attend(eventID: UUID) async throws {
        try await client.rpc("rsvp_event", params: ["p_event_id": eventID]).execute()
    }

    func cancel(eventID: UUID) async throws {
        try await client.rpc("cancel_rsvp", params: ["p_event_id": eventID]).execute()
    }

    func attendees(eventID: UUID) async throws -> [Participant] {
        try await client.rpc("get_event_attendees", params: ["p_event_id": eventID]).execute().value
    }
}
