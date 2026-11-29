import CoreLocation
import SwiftUI

struct ExploreView: View {
    enum Segment: String, CaseIterable, Identifiable {
        case events = "Events", groups = "Groups", people = "People"
        var id: Self { self }
    }

    let state: AppState
    @Binding var segment: Segment
    @State private var query = ""
    @State private var filters = ExploreFilters()
    @State private var showsFilters = false
    @State private var cityCoordinate: Coordinate?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Picker("Explore", selection: $segment) {
                    ForEach(Segment.allCases) { segment in Text(segment.rawValue).tag(segment) }
                }
                .pickerStyle(.segmented)
                if segment != .people { categoryChips }
                results
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .navigationTitle("Explore")
        .searchable(text: $query, prompt: "Search events, groups, skills, or people")
        .toolbar {
            if segment != .people {
                Button("Filters", systemImage: "line.3.horizontal.decrease") { showsFilters = true }
            }
        }
        .sheet(isPresented: $showsFilters) { FilterSheet(filters: $filters) }
        .refreshable { await state.refreshCatalog() }
        .task(id: filters.order) { await setDistanceOrigin() }
    }

    private var categoryChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Theme.Spacing.s) {
                CategoryChip(title: "All", isSelected: filters.category == nil) { filters.category = nil }
                ForEach(SkillCategory.allCases) { category in
                    CategoryChip(title: category.rawValue, isSelected: filters.category == category) {
                        filters.category = category
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private var results: some View {
        if state.isBusy && state.events.isEmpty && state.groups.isEmpty && state.people.isEmpty {
            LoadingView()
        } else {
            segmentResults
        }
    }

    @ViewBuilder
    private var segmentResults: some View {
        switch segment {
        case .events:
            if events.isEmpty {
                emptyResults
            } else {
                LazyVStack(spacing: Theme.Spacing.l) {
                    ForEach(events) { event in CatalogEventLink(state: state, event: event) }
                }
            }
        case .groups:
            if groups.isEmpty {
                emptyResults
            } else {
                LazyVStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    ForEach(groups) { group in CatalogGroupLink(state: state, group: group) }
                }
            }
        case .people:
            if people.isEmpty {
                emptyResults
            } else {
                LazyVStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    ForEach(people) { profile in
                        NavigationLink {
                            PublicProfileView(state: state, profile: profile)
                        } label: {
                            HStack(spacing: Theme.Spacing.m) {
                                AvatarView(name: profile.name, url: profile.photoURL)
                                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                                    Text(profile.name)
                                        .font(Theme.Typography.cardTitle)
                                        .foregroundStyle(Theme.Colors.brandDeep)
                                    Text(profile.city)
                                        .font(Theme.Typography.meta)
                                        .foregroundStyle(Theme.Colors.textSecondary)
                                }
                            }
                            .frame(minHeight: Theme.Size.control)
                            .accessibilityElement(children: .combine)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var emptyResults: some View {
        EmptyState(title: "No matches", message: "Try a different search or update your filters.", icon: "magnifyingglass")
    }

    private var events: [Event] {
        let now = Date.now
        return state.discoverableEvents.filter { event in
            let city = state.city(for: event)
            return event.status == .scheduled && event.startsAt > now
                && (filters.category == nil || state.category(for: event) == filters.category)
                && (filters.mode == nil || event.mode == filters.mode)
                && (filters.maxCredits.map { event.creditCost <= $0 } ?? true)
                && (!filters.hasSpots || event.spotsLeft > 0)
                && (filters.city.isEmpty || city?.localizedCaseInsensitiveContains(filters.city) == true)
                && filters.matches(date: event.startsAt, now: now)
                && matches(event.title, event.description, event.locationLabel, state.skillName(for: event.skillID))
        }.sorted { lhs, rhs in
            switch filters.order {
            case .soonest:
                break
            case .nearest:
                let lhsDistance = distanceRank(lhs), rhsDistance = distanceRank(rhs)
                if lhsDistance != rhsDistance { return lhsDistance < rhsDistance }
            case .topRated:
                let lhsRating = state.person(lhs.hostID)?.averageRating ?? 0
                let rhsRating = state.person(rhs.hostID)?.averageRating ?? 0
                if lhsRating != rhsRating { return lhsRating > rhsRating }
            }
            return (lhs.startsAt, lhs.title) < (rhs.startsAt, rhs.title)
        }
    }

    private var groups: [Group] {
        state.discoverableGroups.filter { group in
            (filters.category == nil || group.category == filters.category)
                && (filters.city.isEmpty || group.city.localizedCaseInsensitiveContains(filters.city))
                && matches(group.name, group.description, group.category.rawValue, state.skillName(for: group.skillID))
        }
    }

    private var people: [PublicProfile] {
        state.people.filter { !state.blockedIDs.contains($0.id) && matches($0.name, $0.city, $0.bio) }
    }

    private func distanceRank(_ event: Event) -> (Int, Double) {
        if let origin = cityCoordinate, let latitude = event.lat, let longitude = event.lng {
            let centre = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
            return (0, centre.distance(from: CLLocation(latitude: latitude, longitude: longitude)))
        }
        if let city = state.city(for: event), city.caseInsensitiveCompare(state.profile?.city ?? "") == .orderedSame {
            return (1, 0)
        }
        return (event.mode == .online ? 2 : 3, 0)
    }

    private func setDistanceOrigin() async {
        guard filters.order == .nearest, let city = state.profile?.city.trimmed, !city.isEmpty else { return }
        if state.isDemo {
            cityCoordinate = city.caseInsensitiveCompare("Bangalore") == .orderedSame
                ? DemoSeed.location(for: "Cubbon Park") : nil
        } else {
            cityCoordinate = try? await SystemGeocodingService().coordinate(for: city)
        }
    }

    private func matches(_ values: String...) -> Bool {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty || values.contains { $0.localizedCaseInsensitiveContains(term) }
    }
}
