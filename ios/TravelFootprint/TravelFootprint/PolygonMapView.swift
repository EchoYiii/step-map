import SwiftUI
import MapKit

/// 全屏点亮地图：用 MKMapView 渲染真实地图，板块用多边形叠加并按到访次数着色
struct PolygonMapView: UIViewRepresentable {
    let level: GeoLevel
    let counts: [String: Int]
    let selectedID: String?
    let focusRegion: MKCoordinateRegion?
    let focusToken: Int
    let onTap: (GeoRegion) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView(frame: .zero)
        map.delegate = context.coordinator
        map.mapType = .standard
        map.pointOfInterestFilter = .excludingAll
        map.showsCompass = false
        map.showsScale = false
        map.showsUserLocation = false
        map.isRotateEnabled = false
        map.isPitchEnabled = false
        map.setRegion(level.initialRegion, animated: false)

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        map.addGestureRecognizer(tap)

        context.coordinator.bind(map: map, parent: self)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        context.coordinator.apply(parent: self, map: map)
    }

    static func signature(level: GeoLevel, counts: [String: Int], selectedID: String?) -> String {
        var parts: [String] = [level.id, selectedID ?? "-"]
        for r in level.regions {
            let c = counts[r.id] ?? 0
            if c > 0 { parts.append("\(r.id)=\(c)") }
        }
        return parts.joined(separator: ",")
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: PolygonMapView
        weak var map: MKMapView?
        var currentCounts: [String: Int] = [:]
        var currentSelected: String?
        var currentLevelKey = ""
        var signature = ""
        var lastFocusToken = 0

        init(_ parent: PolygonMapView) {
            self.parent = parent
            self.signature = PolygonMapView.signature(level: parent.level, counts: parent.counts, selectedID: parent.selectedID)
        }

        func bind(map: MKMapView, parent: PolygonMapView) {
            self.map = map
            self.parent = parent
            rebuild()
        }

        func apply(parent: PolygonMapView, map: MKMapView) {
            self.parent = parent
            self.map = map
            let newSignature = PolygonMapView.signature(level: parent.level, counts: parent.counts, selectedID: parent.selectedID)
            let levelChanged = currentLevelKey != parent.level.id
            if newSignature != signature || levelChanged {
                signature = newSignature
                rebuild()
                if levelChanged && !currentLevelKey.isEmpty {
                    map.setRegion(parent.level.initialRegion, animated: true)
                }
            }
            if parent.focusToken != lastFocusToken {
                lastFocusToken = parent.focusToken
                if let target = parent.focusRegion {
                    map.setRegion(target, animated: true)
                }
            }
        }

        func rebuild() {
            guard let map = map else { return }
            let level = parent.level
            let counts = parent.counts
            currentLevelKey = level.id
            currentCounts = counts
            currentSelected = parent.selectedID

            map.removeOverlays(map.overlays)

            let unlit = level.regions.filter { (counts[$0.id] ?? 0) == 0 }
            let lit = level.regions
                .filter { (counts[$0.id] ?? 0) > 0 }
                .sorted { (counts[$0.id] ?? 0) < (counts[$1.id] ?? 0) }

            var overlays: [MKOverlay] = []
            for r in unlit + lit {
                for poly in r.polygons {
                    guard let outer = poly.first, outer.count >= 3 else { continue }
                    let polygon = MKPolygon(coordinates: outer, count: outer.count)
                    polygon.title = r.id
                    overlays.append(polygon)
                }
            }
            map.addOverlays(overlays, level: .aboveRoads)
        }

        @objc func handleTap(_ g: UITapGestureRecognizer) {
            guard g.state == .ended, let map = map else { return }
            let point = g.location(in: map)
            let coord = map.convert(point, toCoordinateFrom: map)
            for r in parent.level.regions where GeoStore.contains(r, latitude: coord.latitude, longitude: coord.longitude) {
                parent.onTap(r)
                return
            }
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            guard let polygon = overlay as? MKPolygon else {
                return MKOverlayRenderer(overlay: overlay)
            }
            let renderer = MKPolygonRenderer(polygon: polygon)
            let id = polygon.title ?? ""
            let c = currentCounts[id] ?? 0
            renderer.fillColor = UIColor(hex: Palette.pinkHex(c), alpha: 0.92)
            let isSelected = (id == currentSelected)
            renderer.strokeColor = isSelected ? UIColor(hex: 0x9B7ACC) : UIColor.white
            renderer.lineWidth = isSelected ? 3.0 : 1.0
            return renderer
        }
    }
}
