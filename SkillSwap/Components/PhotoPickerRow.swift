import PhotosUI
import SwiftUI

struct PhotoPickerRow: View {
    @Binding var photo: Data?
    let state: AppState
    var subject = "cover"
    @State private var item: PhotosPickerItem?

    var body: some View {
        PhotosPicker(selection: $item, matching: .images) {
            Label(photo == nil ? "Choose a \(subject) photo" : "Change \(subject) photo", systemImage: "photo")
        }
        .task(id: item) {
            guard let item else { return }
            do {
                guard let bytes = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: bytes), let jpeg = ShareablePhoto.jpeg(from: image) else {
                    throw AppError.operationFailed("Couldn’t open that photo. Choose another image.")
                }
                try Task.checkCancellation()
                photo = jpeg
            } catch is CancellationError {
                return
            } catch {
                state.presentedError = .operationFailed("Couldn’t open that photo. Choose another image.")
            }
        }

        if let photo, let image = UIImage(data: photo) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: Theme.Size.photoPreview)
                .accessibilityLabel("Selected \(subject) photo")
        }
    }
}
