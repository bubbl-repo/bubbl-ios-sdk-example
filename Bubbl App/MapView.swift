//
//  MapView.swift
//  Bubbl Internal
//
//  Generic reusable MapKit wrapper.
//

import SwiftUI
import MapKit

struct MapView: UIViewRepresentable {
    @Binding var region: MKCoordinateRegion
    var overlays: [MKOverlay]

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.showsUserLocation = true
        map.delegate = context.coordinator
        map.setRegion(region, animated: false)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        map.setRegion(region, animated: true)

        map.removeOverlays(map.overlays)
        map.addOverlays(overlays)
    }

    func makeCoordinator() -> Coord { Coord() }

    final class Coord: NSObject, MKMapViewDelegate {

        // Polygons = blue outline / light fill
        // Circles  = green outline / light fill
        func mapView(_ mapView: MKMapView,
                     rendererFor overlay: MKOverlay) -> MKOverlayRenderer {

            if let poly = overlay as? MKPolygon {
                let r = MKPolygonRenderer(polygon: poly)
                r.strokeColor = .systemBlue
                r.fillColor   = UIColor.systemBlue.withAlphaComponent(0.15)
                r.lineWidth   = 1
                return r
            }
            if let circle = overlay as? MKCircle {
                let r = MKCircleRenderer(circle: circle)
                r.strokeColor = .systemGreen
                r.fillColor   = UIColor.systemGreen.withAlphaComponent(0.12)
                r.lineWidth   = 1
                return r
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}
