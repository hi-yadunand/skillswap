import SwiftUI

struct CatalogView: View {
    let state: AppState
    let profile: Profile

    var body: some View {
        TabView {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                        greeting
                        events
                        groups
                    }
                    .padding(Theme.Spacing.l)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(Theme.Colors.background)
                .navigationTitle("Home")
                .refreshable { await state.refreshCatalog() }
            }
            .tabItem { Label("Home", systemImage: "house") }

            NavigationStack {
                List {
                    if let data = state.demoPhoto, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: Theme.Size.photoPreview)
                            .accessibilityLabel("Profile photo")
                    } else if let url = profile.photoURL {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            ProgressView()
                        }
                        .frame(maxHeight: Theme.Size.photoPreview)
                        .accessibilityLabel("Profile photo")
                    }
                    Text(profile.name)
                        .font(Theme.Typography.sectionTitle)
                        .foregroundStyle(Theme.Colors.brandDeep)
                    if !profile.city.isEmpty { Text(profile.city) }
                    if !profile.bio.isEmpty { Text(profile.bio) }
                    Text("Credits: \(profile.credits)")
                    Button(state.isDemo ? "Exit Demo mode" : "Log out") {
                        Task { await state.signOut() }
                    }
                }
                .navigationTitle("Profile")
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
    }

    private var greeting: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                hello
                Spacer()
                credits
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                hello
                credits
            }
        }
    }

    private var hello: some View {
        Text("Hi, \(profile.name.split(separator: " ").first.map(String.init) ?? "there")")
            .font(Theme.Typography.screenTitle)
            .foregroundStyle(Theme.Colors.brandDeep)
            .accessibilityAddTraits(.isHeader)
    }

    private var credits: some View {
        Label("\(profile.credits) credits", systemImage: "circle.hexagongrid.fill")
            .font(Theme.Typography.meta)
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.vertical, Theme.Spacing.s)
            .background(Theme.Colors.surface, in: Capsule())
    }

    private var events: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            sectionTitle("Events near you")
            if state.events.isEmpty {
                Text("New events will appear here.").foregroundStyle(Theme.Colors.textSecondary)
            }
            ForEach(state.events) { event in
                let category = state.groups.first(where: { $0.id == event.groupID })?.category ?? .academics
                NavigationLink {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                            CoverView(url: event.coverURL, category: category)
                            dateLine(event)
                            Text(event.description).font(Theme.Typography.body)
                            Label(event.locationLabel, systemImage: event.mode == .online ? "video" : "mappin")
                            if event.mode == .inPerson {
                                Label("Meet in a public place and tell a friend.", systemImage: "shield")
                                    .foregroundStyle(Theme.Colors.brandDeep)
                            }
                        }
                        .padding(Theme.Spacing.l)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .navigationTitle(event.title)
                    .navigationBarTitleDisplayMode(.inline)
                } label: {
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        CoverView(url: event.coverURL, category: category)
                        dateLine(event)
                        Text(event.title)
                            .font(Theme.Typography.cardTitle)
                            .foregroundStyle(Theme.Colors.textPrimary)
                        Text("\(event.locationLabel) · \(event.attendeeCount) going · \(event.creditCost) credit")
                            .font(Theme.Typography.meta)
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                    .padding(Theme.Spacing.m)
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.Radius.card)
                            .strokeBorder(Theme.Colors.separator, lineWidth: Theme.Size.border)
                    }
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var groups: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            sectionTitle("Groups you may like")
            if state.groups.isEmpty {
                Text("New groups will appear here.").foregroundStyle(Theme.Colors.textSecondary)
            }
            ForEach(state.groups) { group in
                NavigationLink {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                            CoverView(url: group.coverURL, category: group.category)
                            Text(group.description).font(Theme.Typography.body)
                        }
                        .padding(Theme.Spacing.l)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .navigationTitle(group.name)
                    .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                            Text(group.name)
                                .font(Theme.Typography.cardTitle)
                                .foregroundStyle(Theme.Colors.brandDeep)
                            Text("\(group.memberCount) members · \(group.city)")
                                .font(Theme.Typography.meta)
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }
                    } icon: {
                        Image(systemName: group.category.icon)
                    }
                    .frame(minHeight: Theme.Size.control)
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(Theme.Typography.sectionTitle)
            .foregroundStyle(Theme.Colors.brandDeep)
            .accessibilityAddTraits(.isHeader)
    }

    private func dateLine(_ event: Event) -> some View {
        Text(DateLine.format(event.startsAt))
            .font(Theme.Typography.date)
            .tracking(Theme.Typography.dateTracking)
            .foregroundStyle(Theme.Colors.brandPrimary)
    }
}
