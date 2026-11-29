import SwiftUI

struct FilterSheet: View {
    @Binding var filters: ExploreFilters
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Picker("Date", selection: $filters.dateRange) {
                    ForEach(ExploreFilters.DateRange.allCases) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                if filters.dateRange == .custom {
                    DatePicker("From", selection: $filters.fromDate, displayedComponents: .date)
                    DatePicker("Through", selection: $filters.throughDate, in: filters.fromDate..., displayedComponents: .date)
                }
                Picker("Format", selection: $filters.mode) {
                    Text("All formats").tag(nil as Event.Mode?)
                    ForEach(Event.Mode.allCases) { mode in Text(mode.label).tag(Optional(mode)) }
                }
                TextField("City", text: $filters.city)
                Picker("Maximum cost", selection: $filters.maxCredits) {
                    Text("Any cost").tag(nil as Int?)
                    ForEach(1...3, id: \.self) { credits in
                        Text(credits == 1 ? "1 credit" : "\(credits) credits").tag(Optional(credits))
                    }
                }
                Toggle("Has spots", isOn: $filters.hasSpots)
                Picker("Sort events", selection: $filters.order) {
                    ForEach(ExploreFilters.Order.allCases) { order in Text(order.rawValue).tag(order) }
                }
                Button("Reset filters") { filters = ExploreFilters() }
            }
            .onChange(of: filters.fromDate) { _, start in
                if filters.throughDate < start { filters.throughDate = start }
            }
            .navigationTitle("Filters")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
