import Foundation
import Supabase

enum SessionAction: Equatable {
    case accept, decline, cancel, complete
}

@MainActor
protocol SessionService {
    func sessions() async throws -> [LearningSession]
    func options(for teacherID: UUID) async throws -> TeacherOptions
    func request(_ draft: SessionDraft, teacherID: UUID) async throws
    func update(sessionID: UUID, action: SessionAction) async throws
}

struct LiveSessionService: SessionService {
    let client: SupabaseClient

    func sessions() async throws -> [LearningSession] {
        try await client.from("sessions").select().order("scheduled_at", ascending: false).execute().value
    }

    func options(for teacherID: UUID) async throws -> TeacherOptions {
        try await client.rpc("get_teacher_options", params: ["p_teacher_id": teacherID]).execute().value
    }

    func request(_ draft: SessionDraft, teacherID: UUID) async throws {
        guard let skillID = draft.skillID, let date = draft.scheduledAt else {
            throw AppError.unavailable("Choose a skill and an available time.")
        }
        try await client.rpc("request_session", params: Payload(
            p_id: draft.id, p_teacher_id: teacherID, p_skill_id: skillID, p_mode: draft.mode.rawValue,
            p_starts_at: ISO8601DateFormatter().string(from: date), p_duration: draft.durationMinutes
        )).execute()
    }

    func update(sessionID: UUID, action: SessionAction) async throws {
        switch action {
        case .accept, .decline:
            try await client.rpc("respond_to_session", params: Response(
                p_session_id: sessionID, p_accept: action == .accept
            )).execute()
        case .cancel:
            try await client.rpc("cancel_session", params: ["p_session_id": sessionID]).execute()
        case .complete:
            try await client.rpc("complete_session", params: ["p_session_id": sessionID]).execute()
        }
    }

    private struct Payload: Encodable {
        let p_id: UUID
        let p_teacher_id: UUID
        let p_skill_id: Int
        let p_mode: String
        let p_starts_at: String
        let p_duration: Int
    }

    private struct Response: Encodable {
        let p_session_id: UUID
        let p_accept: Bool
    }
}
