import CoreLocation
import MapKit

extension Array where Element == CLLocationCoordinate2D {
    /// Returns the centroid and the max distance (=radius) to any vertex.
    func centerAndMaxRadius() -> (center: CLLocationCoordinate2D,
                                  radius: CLLocationDistance)? {

        guard !isEmpty else { return nil }

        // Centroid
        let sum = reduce((lat: 0.0, lon: 0.0)) { acc, p in
            (acc.lat + p.latitude, acc.lon + p.longitude)
        }
        let centre = CLLocationCoordinate2D(latitude: sum.lat / Double(count),
                                            longitude: sum.lon / Double(count))

        // Max distance
        let centreLoc = CLLocation(latitude: centre.latitude,
                                   longitude: centre.longitude)

        let radius = map {
            centreLoc.distance(from: CLLocation(latitude: $0.latitude,
                                                longitude: $0.longitude))
        }.max() ?? 0

        return (centre, radius)
    }
}
