import SwiftUI

struct ChatListView: View {
    let state: AppState
    @State private var latest: [Message] = []

    var body: some View {
        List {
            if threads.isEmpty {
                EmptyState(
                    title: "No conversations yet", message: "Join a group or RSVP to an event to start chatting.",
                    icon: "bubble.left.and.bubble.right"
                )
            }
            ForEach(threads) { thread in
                let message = lastMessage(in: thread)
                NavigationLink {
                    ChatThreadView(state: state, thread: thread)
                } label: {
                    HStack(alignment: .top, spacing: Theme.Spacing.m) {
                        Image(systemName: thread.kind.icon).foregroundStyle(Theme.Colors.brandDeep)
                        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                            Text(thread.title).font(Theme.Typography.cardTitle)
                            Text(message?.body ?? "Start the conversation")
                                .font(Theme.Typography.meta)
                                .foregroundStyle(Theme.Colors.textSecondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        if let message {
                            VStack(alignment: .trailing, spacing: Theme.Spacing.xs) {
                                Text(message.createdAt, format: .dateTime.hour().minute())
                                    .font(Theme.Typography.meta)
                                    .foregroundStyle(Theme.Colors.textSecondary)
                                if message.senderID != state.profile?.id, message.createdAt > state.lastRead(thread) {
                                    Circle().fill(Theme.Colors.brandPrimary)
                                        .frame(width: Theme.Size.unreadDot, height: Theme.Size.unreadDot)
                                        .accessibilityLabel("Unread")
                                }
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .navigationTitle("Chat")
        .refreshable { await load() }
        .task {
            await load()
            guard let updates = state.chatUpdates() else { return }
            do {
                for try await _ in updates { await load() }
            } catch {
                if !Task.isCancelled {
                    state.presentedError = .operationFailed("Chat updates disconnected. Pull to refresh for recent messages.")
                }
            }
        }
    }

    private var threads: [ChatThread] {
        state.chatThreads.sorted {
            let lhs = lastMessage(in: $0)?.createdAt ?? .distantPast
            let rhs = lastMessage(in: $1)?.createdAt ?? .distantPast
            return lhs == rhs ? $0.title < $1.title : lhs > rhs
        }
    }

    private func lastMessage(in thread: ChatThread) -> Message? {
        latest.first { $0.belongs(to: thread) }
    }

    private func load() async {
        if let messages = await state.chatMessages() { latest = messages }
    }
}
