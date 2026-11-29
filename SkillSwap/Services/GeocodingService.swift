import CoreLocation
import MapKit

@MainActor
protocol GeocodingService {
    func coordinate(for address: String) async throws -> Coordinate?
}

struct SystemGeocodingService: GeocodingService {
    func coordinate(for address: String) async throws -> Coordinate? {
        if #available(iOS 26, *) {
            guard let request = MKGeocodingRequest(addressString: address),
                  let place = try await request.mapItems.first else { return nil }
            let point = place.location.coordinate
            return Coordinate(latitude: point.latitude, longitude: point.longitude)
        } else {
            return try await legacyCoordinate(for: address)
        }
    }

    @available(iOS, deprecated: 26.0)
    private func legacyCoordinate(for address: String) async throws -> Coordinate? {
        guard let place = try await CLGeocoder().geocodeAddressString(address).first,
              let point = place.location?.coordinate else { return nil }
        return Coordinate(latitude: point.latitude, longitude: point.longitude)
    }
}

struct MockGeocodingService: GeocodingService {
    func coordinate(for address: String) async throws -> Coordinate? { DemoSeed.location(for: address) }
}
