import MapKit
import CoreLocation
import Combine

//final class LocationWatcher: NSObject, ObservableObject, CLLocationManagerDelegate {
//
//    @Published var latest: CLLocationCoordinate2D?   // ◀︎ only the raw coord
//
//    private let manager = CLLocationManager()
//
//    override init() {
//        super.init()
//        manager.delegate = self
//        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
//        if manager.authorizationStatus == .notDetermined {
//            manager.requestWhenInUseAuthorization()
//        }
//        manager.startUpdatingLocation()
//    }
//
//    func locationManager(_ manager: CLLocationManager,
//                         didUpdateLocations locs: [CLLocation]) {
//        latest = locs.last?.coordinate
//    }
//}

final class LocationWatcher: NSObject, ObservableObject, CLLocationManagerDelegate {

    @Published var latest: CLLocationCoordinate2D?
    @Published var status: CLAuthorizationStatus

    private let manager = CLLocationManager()

    override init() {
        self.status = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters

        // If not asked yet, ask; otherwise start if already authorized
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
            manager.requestLocation()   // one-shot for instant jump
        default:
            break
        }
    }

    // iOS 14+
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        handleAuthChange(manager)
    }

    // iOS 13
    func locationManager(_ manager: CLLocationManager,
                         didChangeAuthorization status: CLAuthorizationStatus) {
        handleAuthChange(manager)
    }

    private func handleAuthChange(_ manager: CLLocationManager) {
        status = manager.authorizationStatus
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
            manager.requestLocation()
        default:
            manager.stopUpdatingLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        latest = locs.last?.coordinate
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error)")
    }

    func start() { manager.startUpdatingLocation(); manager.requestLocation() }
    func requestOneShot() { manager.requestLocation() }
}
