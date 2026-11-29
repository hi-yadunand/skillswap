import Foundation
import Supabase

@MainActor
protocol ReviewService {
    func reviews(of personID: UUID) async throws -> [Review]
    func rateEvent(id: UUID, rating: Int, comment: String) async throws
    func rateSession(id: UUID, rating: Int, comment: String) async throws
}

struct LiveReviewService: ReviewService {
    let client: SupabaseClient

    func reviews(of personID: UUID) async throws -> [Review] {
        try await client.from("reviews").select().eq("reviewee_id", value: personID)
            .order("created_at", ascending: false).execute().value
    }

    func rateEvent(id: UUID, rating: Int, comment: String) async throws {
        try await client.rpc("submit_review", params: Payload(
            p_event_id: id, p_rating: rating, p_comment: comment
        )).execute()
    }

    func rateSession(id: UUID, rating: Int, comment: String) async throws {
        try await client.rpc("submit_session_review", params: SessionPayload(
            p_session_id: id, p_rating: rating, p_comment: comment
        )).execute()
    }

    private struct SessionPayload: Encodable {
        let p_session_id: UUID
        let p_rating: Int
        let p_comment: String
    }

    private struct Payload: Encodable {
        let p_event_id: UUID
        let p_rating: Int
        let p_comment: String
    }
}

final class MockReviewService: ReviewService {
    let catalog: MockCatalogService
    let profiles: MockProfileService
    let rsvps: MockRsvpService
    let sessions: MockSessionService
    private var entries: [Review] = []

    init(catalog: MockCatalogService, profiles: MockProfileService, rsvps: MockRsvpService, sessions: MockSessionService) {
        self.catalog = catalog
        self.profiles = profiles
        self.rsvps = rsvps
        self.sessions = sessions
        for event in catalog.eventRecords where event.status == .completed {
            if let reviewer = catalog.personRecords.first(where: { $0.id != event.hostID }) {
                entries.append(Review(
                    id: UUID(), eventID: event.id, sessionID: nil, reviewerID: reviewer.id, revieweeID: event.hostID,
                    rating: 5, comment: "A welcoming group and a clear explanation.", createdAt: event.startsAt
                ))
            }
        }
    }

    func reviews(of personID: UUID) async throws -> [Review] {
        entries.filter { $0.revieweeID == personID }.sorted { $0.createdAt > $1.createdAt }
    }

    func rateEvent(id: UUID, rating: Int, comment: String) async throws {
        let reviewer = profiles.profile.id
        let eligible = try await rsvps.entries().contains { $0.eventID == id && $0.status == .attended }
        guard eligible, (1...5).contains(rating), comment.count <= 1_000,
              let event = catalog.eventRecords.first(where: { $0.id == id && $0.status == .completed }) else {
            throw AppError.unavailable("Reviews are available after you attend a completed event.")
        }
        guard !entries.contains(where: { $0.eventID == id && $0.reviewerID == reviewer }) else {
            throw AppError.unavailable("You’ve already reviewed this event.")
        }
        entries.append(Review(
            id: UUID(), eventID: id, sessionID: nil, reviewerID: reviewer, revieweeID: event.hostID,
            rating: rating, comment: comment.trimmed, createdAt: .now
        ))
        updateRating(personID: event.hostID)
    }

    func rateSession(id: UUID, rating: Int, comment: String) async throws {
        let reviewer = profiles.profile.id
        guard (1...5).contains(rating), comment.count <= 1_000,
              let session = try await sessions.sessions().first(where: { $0.id == id && $0.status == .completed }),
              let partner = session.otherParticipant(besides: reviewer) else {
            throw AppError.unavailable("Reviews are available after a completed session.")
        }
        guard !entries.contains(where: { $0.sessionID == id && $0.reviewerID == reviewer }) else {
            throw AppError.unavailable("You’ve already reviewed this session.")
        }
        entries.append(Review(
            id: UUID(), eventID: nil, sessionID: id, reviewerID: reviewer, revieweeID: partner,
            rating: rating, comment: comment.trimmed, createdAt: .now
        ))
        updateRating(personID: partner)
    }

    private func updateRating(personID: UUID) {
        if let index = catalog.personRecords.firstIndex(where: { $0.id == personID }) {
            let reviews = entries.filter { $0.revieweeID == personID }
            catalog.personRecords[index].reviewCount = reviews.count
            catalog.personRecords[index].averageRating = Double(reviews.reduce(0) { $0 + $1.rating }) / Double(reviews.count)
        }
    }
}
