import Foundation
import Supabase

@MainActor
protocol CommunitySafetyService {
    func blockedPeople() async throws -> Set<UUID>
    func setBlocked(_ blocked: Bool, personID: UUID) async throws
    func report(_ subject: ReportSubject, reason: String) async throws
}

struct LiveCommunitySafetyService: CommunitySafetyService {
    let client: SupabaseClient

    func blockedPeople() async throws -> Set<UUID> {
        let rows: [Blocked] = try await client.from("blocks").select("blocked_id").execute().value
        return Set(rows.map(\.blocked_id))
    }

    func setBlocked(_ blocked: Bool, personID: UUID) async throws {
        try await client.rpc("set_blocked", params: BlockChange(p_person_id: personID, p_blocked: blocked)).execute()
    }

    func report(_ subject: ReportSubject, reason: String) async throws {
        try await client.rpc("report_content", params: Report(
            p_kind: subject.kind, p_subject_id: subject.id, p_reason: reason
        )).execute()
    }

    private struct Blocked: Decodable { let blocked_id: UUID }

    private struct BlockChange: Encodable {
        let p_person_id: UUID
        let p_blocked: Bool
    }

    private struct Report: Encodable {
        let p_kind: String
        let p_subject_id: UUID
        let p_reason: String
    }
}

final class MockCommunitySafetyService: CommunitySafetyService {
    private(set) var blockedIDs: Set<UUID> = []
    private var reports: [(ReportSubject, String)] = []

    func blockedPeople() async throws -> Set<UUID> { blockedIDs }

    func setBlocked(_ blocked: Bool, personID: UUID) async throws {
        if blocked {
            blockedIDs.insert(personID)
        } else {
            blockedIDs.remove(personID)
        }
    }

    func report(_ subject: ReportSubject, reason: String) async throws {
        reports.append((subject, reason))
    }
}
