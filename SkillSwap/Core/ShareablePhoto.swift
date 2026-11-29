import UIKit

enum ShareablePhoto {
    static func jpeg(from image: UIImage) -> Data? {
        let longerSide = max(image.size.width, image.size.height)
        guard longerSide > 0 else { return nil }
        let scale = min(1, 1600 / longerSide)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.jpegData(withCompressionQuality: 0.83) { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
