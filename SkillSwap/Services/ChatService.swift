import Foundation
import Supabase

@MainActor
protocol ChatService {
    func summaries() async throws -> [Message]
    func messages(in thread: ChatThread) async throws -> [Message]
    func send(_ body: String, in thread: ChatThread) async throws
    func updates(for thread: ChatThread?) -> AsyncThrowingStream<Void, Error>
}

struct LiveChatService: ChatService {
    let client: SupabaseClient

    func summaries() async throws -> [Message] {
        try await client.rpc("get_chat_summaries").execute().value
    }

    func messages(in thread: ChatThread) async throws -> [Message] {
        let latest: [Message] = try await client.from("messages").select()
            .eq(thread.kind.column, value: thread.subjectID)
            .order("created_at", ascending: false).order("id", ascending: false)
            .limit(150).execute().value
        return Array(latest.reversed())
    }

    func send(_ body: String, in thread: ChatThread) async throws {
        try await client.rpc("send_message", params: Payload(
            p_kind: thread.kind.rawValue, p_subject_id: thread.subjectID, p_body: body
        )).execute()
    }

    func updates(for thread: ChatThread?) -> AsyncThrowingStream<Void, Error> {
        AsyncThrowingStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let task = Task {
                let channel = client.realtimeV2.channel("skillswap-chat-\(UUID().uuidString)")
                let filter = thread.map { RealtimePostgresFilter.eq($0.kind.column, value: $0.subjectID.uuidString) }
                let stream = channel.postgresChange(InsertAction.self, table: "messages", filter: filter)
                do {
                    try await channel.subscribeWithError()
                    continuation.yield(())
                    for await _ in stream { continuation.yield(()) }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
                await client.realtimeV2.removeChannel(channel)
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private struct Payload: Encodable {
        let p_kind: String
        let p_subject_id: UUID
        let p_body: String
    }
}
