import SwiftUI
import MapKit

/// 地图组件（与 Android 的 Amap.kt 接口保持一致）。
/// Android 使用高德 3D 地图 SDK；iOS 这里用系统 MapKit 实现同样的覆盖物能力，
/// 如需完全对齐高德底图，可在 Podfile 引入 AMap3DMap 后替换 MapView 实现。
struct MapPoint {
    let lat: Double
    let lon: Double
}

struct MapMarker: Identifiable {
    let id = UUID()
    let lat: Double
    let lon: Double
    var title: String = ""
    var hue: Float = 240
}

struct MapCircle {
    let lat: Double
    let lon: Double
    let radius: Double
    var strokeColor: UIColor = UIColor(red: 0x5E / 255.0, green: 0xA1 / 255.0, blue: 0xFF / 255.0, alpha: 1)
    var fillColor: UIColor = UIColor(red: 0x5E / 255.0, green: 0xA1 / 255.0, blue: 0xFF / 255.0, alpha: 0.12)
}

struct MapPolygon {
    let points: [MapPoint]
    var strokeColor: UIColor = UIColor(red: 0x5E / 255.0, green: 0xA1 / 255.0, blue: 0xFF / 255.0, alpha: 1)
    var fillColor: UIColor = UIColor(red: 0x5E / 255.0, green: 0xA1 / 255.0, blue: 0xFF / 255.0, alpha: 0.12)
}

final class AmapController {
    weak var mapView: MKMapView?
    var currentZoom: Float {
        guard let mapView = mapView else { return 16 }
        let span = mapView.region.span.longitudeDelta
        return Float(log2(360.0 / max(span, 0.0001)))
    }
    func moveTo(lat: Double, lon: Double, zoom: Float? = nil) {
        guard let mapView = mapView else { return }
        let z = min(max(zoom ?? currentZoom, 3), 20)
        let span = 360.0 / pow(2.0, Double(z))
        let region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                                        span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span))
        mapView.setRegion(region, animated: true)
    }
    func zoomIn() { moveTo(lat: mapView?.region.center.latitude ?? 0, lon: mapView?.region.center.longitude ?? 0, zoom: currentZoom + 1) }
    func zoomOut() { moveTo(lat: mapView?.region.center.latitude ?? 0, lon: mapView?.region.center.longitude ?? 0, zoom: currentZoom - 1) }
    func zoomTo(_ zoom: Float) { moveTo(lat: mapView?.region.center.latitude ?? 0, lon: mapView?.region.center.longitude ?? 0, zoom: zoom) }
}

struct AmapView: UIViewRepresentable {
    var lat: Double
    var lon: Double
    var zoom: Float = 16
    var markers: [MapMarker] = []
    var circles: [MapCircle] = []
    var polygons: [MapPolygon] = []
    var recenterKey: Int = 0
    var onReady: (AmapController) -> Void = { _ in }
    var onCameraIdle: ((Double, Double, Float) -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsCompass = false
        map.showsScale = false
        map.isRotateEnabled = false
        map.isPitchEnabled = false
        map.showsUserLocation = false
        let ctrl = AmapController()
        ctrl.mapView = map
        DispatchQueue.main.async { onReady(ctrl) }
        if lat != 0 || lon != 0 {
            ctrl.moveTo(lat: lat, lon: lon, zoom: zoom)
        }
        context.coordinator.recenterKey = recenterKey
        context.coordinator.sync(map, markers: markers, circles: circles, polygons: polygons)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        if context.coordinator.recenterKey != recenterKey {
            context.coordinator.recenterKey = recenterKey
            if lat != 0 || lon != 0 { context.coordinator.ctrl.moveTo(lat: lat, lon: lon, zoom: zoom) }
        }
        context.coordinator.sync(map, markers: markers, circles: circles, polygons: polygons)
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: AmapView
        let ctrl = AmapController()
        var recenterKey = 0

        init(_ parent: AmapView) {
            self.parent = parent
        }

        func sync(_ map: MKMapView, markers: [MapMarker], circles: [MapCircle], polygons: [MapPolygon]) {
            ctrl.mapView = map
            map.removeAnnotations(map.annotations)
            map.removeOverlays(map.overlays.filter { !($0 is MKUserLocation) })
            for p in polygons where p.points.count >= 3 {
                let coords = p.points.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }
                let overlay = MKPolygon(coordinates: coords, count: coords.count)
                objc_setAssociatedObject(overlay, &AssociatedKeys.stroke, p.strokeColor, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                objc_setAssociatedObject(overlay, &AssociatedKeys.fill, p.fillColor, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                map.addOverlay(overlay)
            }
            for c in circles {
                let overlay = MKCircle(center: CLLocationCoordinate2D(latitude: c.lat, longitude: c.lon), radius: c.radius)
                objc_setAssociatedObject(overlay, &AssociatedKeys.stroke, c.strokeColor, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                objc_setAssociatedObject(overlay, &AssociatedKeys.fill, c.fillColor, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                map.addOverlay(overlay)
            }
            for m in markers {
                let a = MKPointAnnotation()
                a.coordinate = CLLocationCoordinate2D(latitude: m.lat, longitude: m.lon)
                a.title = m.title
                map.addAnnotation(a)
            }
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let circle = overlay as? MKCircle {
                let r = MKCircleRenderer(circle: circle)
                r.strokeColor = objc_getAssociatedObject(circle, &AssociatedKeys.stroke) as? UIColor ?? .systemBlue
                r.fillColor = objc_getAssociatedObject(circle, &AssociatedKeys.fill) as? UIColor ?? .systemBlue.withAlphaComponent(0.12)
                r.lineWidth = 2
                return r
            }
            if let poly = overlay as? MKPolygon {
                let r = MKPolygonRenderer(polygon: poly)
                r.strokeColor = objc_getAssociatedObject(poly, &AssociatedKeys.stroke) as? UIColor ?? .systemBlue
                r.fillColor = objc_getAssociatedObject(poly, &AssociatedKeys.fill) as? UIColor ?? .systemBlue.withAlphaComponent(0.12)
                r.lineWidth = 2
                return r
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            let c = mapView.region.center
            parent.onCameraIdle?(c.latitude, c.longitude, ctrl.currentZoom)
        }
    }

    private enum AssociatedKeys {
        static var stroke: UInt8 = 0
        static var fill: UInt8 = 0
    }
}