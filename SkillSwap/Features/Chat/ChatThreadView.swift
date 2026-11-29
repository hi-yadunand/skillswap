import SwiftUI

struct ChatThreadView: View {
    let state: AppState
    let thread: ChatThread
    @State private var messages: [Message] = []
    @State private var draft = ""
    @State private var isLoading = true

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    if isLoading {
                        ProgressView().accessibilityLabel("Loading messages")
                    } else if messages.isEmpty {
                        EmptyState(title: "Start the conversation", message: "Say hello to the people here.", icon: "bubble.left")
                    }
                    ForEach(messages) { message in
                        bubble(message).id(message.id)
                    }
                }
                .padding(Theme.Spacing.l)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: messages.last?.id) { _, id in
                if let id { scroll.scrollTo(id, anchor: .bottom) }
            }
            .refreshable { await load() }
        }
        .background(Theme.Colors.background)
        .navigationTitle(thread.title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) { composer }
        .task {
            await load()
            guard let updates = state.chatUpdates(thread: thread) else { return }
            do {
                for try await _ in updates { await load() }
            } catch {
                if !Task.isCancelled {
                    state.presentedError = .operationFailed("Chat updates disconnected. Pull to refresh for recent messages.")
                }
            }
        }
    }

    private var composer: some View {
        HStack(spacing: Theme.Spacing.m) {
            TextField("Message", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .font(Theme.Typography.body)
                .padding(Theme.Spacing.s)
                .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.button))
            Button("Send", systemImage: "arrow.up.circle.fill") {
                let text = draft.trimmed
                Task {
                    if await state.sendChatMessage(text, in: thread) {
                        if draft.trimmed == text { draft = "" }
                        await load()
                    }
                }
            }
            .labelStyle(.iconOnly)
            .frame(minWidth: Theme.Size.control, minHeight: Theme.Size.control)
            .disabled(!(1...2_000).contains(draft.trimmed.count) || state.isBusy)
        }
        .padding(Theme.Spacing.m)
        .background(Theme.Colors.background)
    }

    private func bubble(_ message: Message) -> some View {
        let isMine = message.senderID == state.profile?.id
        let name = isMine ? "You" : state.person(message.senderID)?.name ?? "Member"
        return VStack(alignment: isMine ? .trailing : .leading, spacing: Theme.Spacing.xs) {
            HStack(spacing: Theme.Spacing.s) {
                Text(name)
                Text(message.createdAt, format: .dateTime.hour().minute())
            }
            .font(Theme.Typography.meta)
            .foregroundStyle(Theme.Colors.textSecondary)
            Text(message.body)
                .font(Theme.Typography.body)
                .foregroundStyle(isMine ? Theme.Colors.onPrimary : Theme.Colors.textPrimary)
                .padding(Theme.Spacing.m)
                .background(
                    isMine ? Theme.Colors.brandPrimary : Theme.Colors.surface,
                    in: RoundedRectangle(cornerRadius: Theme.Radius.card)
                )
        }
        .frame(maxWidth: .infinity, alignment: isMine ? .trailing : .leading)
        .accessibilityElement(children: .combine)
    }

    private func load() async {
        defer { isLoading = false }
        guard let latest = await state.chatMessages(in: thread) else { return }
        messages = latest
        if let timestamp = latest.last?.createdAt { state.markRead(thread, through: timestamp) }
    }
}
