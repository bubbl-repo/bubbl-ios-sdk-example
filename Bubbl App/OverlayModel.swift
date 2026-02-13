//
//  OverlayModel.swift
//  Bubbl Internal
//
//  Subscribes to Bubbl’s GeofenceService and converts every
//  MKPolygon into:
//     • the polygon itself   (visual fence)
//     • a matching MKCircle  (background-region radius)
//  so your map can draw both.
//

import Foundation
import Combine
import MapKit
import CoreLocation               // for CLLocationDistance
import Bubbl                      // ← Bubbl SDK

// ─────────────────────────────────────────────────────────────
// MARK: OverlayModel
// ─────────────────────────────────────────────────────────────
final class OverlayModel: ObservableObject {

    // Bind this to your MapView.
    @Published var overlays: [MKOverlay] = []

    private var bag = Set<AnyCancellable>()

    init() {
        GeofenceService.shared
            .polygonsPublisherPublic        // already delivers on the main queue
            .sink { [weak self] polys in
                guard let self else { return }

                var items: [MKOverlay] = polys      // 1️⃣ raw polygons

                // 2️⃣ one background circle per polygon
                for poly in polys {
                    if let (centre, radius) = poly.coordinates.centerAndMaxRadius() {
                        // Clamp to Apple-approved range (100-1000 m)
                        let clamped = max(100, min(radius, 1000))
                        items.append(MKCircle(center: centre, radius: clamped))
                    }
                }
                self.overlays = items
            }
            .store(in: &bag)
    }
}
