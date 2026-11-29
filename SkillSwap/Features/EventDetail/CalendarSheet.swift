import EventKitUI
import SwiftUI

struct CalendarSheet: UIViewControllerRepresentable {
    let event: Event
    var service: any CalendarService = SystemCalendarService()
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let controller = EKEventEditViewController()
        controller.eventStore = context.coordinator.store
        controller.event = service.calendarEvent(from: event, in: context.coordinator.store)
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let store = EKEventStore()
        let dismiss: DismissAction

        init(dismiss: DismissAction) { self.dismiss = dismiss }

        nonisolated func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            Task { @MainActor [weak self] in self?.dismiss() }
        }
    }
}
