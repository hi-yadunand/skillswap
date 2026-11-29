import SwiftUI

struct CachedRemoteImage<Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let placeholder: () -> Placeholder

    var body: some View {
        if let url, let saved = RemoteImageCache.images.object(forKey: url as NSURL) {
            saved.image.resizable().scaledToFill()
        } else if let url {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill().onAppear {
                    RemoteImageCache.images.setObject(RemoteImageCache.Entry(image), forKey: url as NSURL)
                }
            } placeholder: {
                placeholder()
            }
        } else {
            placeholder()
        }
    }
}

@MainActor
private enum RemoteImageCache {
    final class Entry {
        let image: Image
        init(_ image: Image) { self.image = image }
    }

    static let images: NSCache<NSURL, Entry> = {
        let cache = NSCache<NSURL, Entry>()
        cache.countLimit = 48
        return cache
    }()
}
