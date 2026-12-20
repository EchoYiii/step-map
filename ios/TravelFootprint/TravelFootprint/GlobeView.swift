import SwiftUI
import SceneKit

/// 会自转、可拖拽、可捏合缩放的 3D 地球仪。点亮的板块直接着色在球面纹理上。
struct GlobeView: UIViewRepresentable {
    let counts: [String: Int]
    var onTap: () -> Void = {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.allowsCameraControl = false
        view.antialiasingMode = .multisampling4X
        view.isPlaying = false

        let scene = SCNScene()
        view.scene = scene

        let earth = SCNNode()
        let sphere = SCNSphere(radius: 1)
        sphere.segmentCount = 72
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = GlobeTexture.render(counts: counts) ?? UIColor.white
        mat.diffuse.wrapS = .repeat
        mat.diffuse.wrapT = .clamp
        sphere.materials = [mat]
        earth.geometry = sphere
        scene.rootNode.addChildNode(earth)

        let camNode = SCNNode()
        let cam = SCNCamera()
        cam.fieldOfView = 46
        cam.zNear = 0.1
        cam.zFar = 60
        camNode.camera = cam
        camNode.position = SCNVector3(x: 0, y: 0, z: 2.9)
        scene.rootNode.addChildNode(camNode)

        context.coordinator.view = view
        context.coordinator.earth = earth
        context.coordinator.cameraNode = camNode
        context.coordinator.signature = GlobeView.signature(counts)
        context.coordinator.onTap = onTap

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)

        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePinch(_:)))
        view.addGestureRecognizer(pinch)

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.require(toFail: pan)
        view.addGestureRecognizer(tap)

        context.coordinator.start()
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.onTap = onTap
        let sig = GlobeView.signature(counts)
        if sig != context.coordinator.signature {
            context.coordinator.signature = sig
            if let texture = GlobeTexture.render(counts: counts) {
                context.coordinator.earth.geometry?.firstMaterial?.diffuse.contents = texture
            }
        }
    }

    static func dismantleUIView(_ uiView: SCNView, coordinator: Coordinator) {
        coordinator.stop()
    }

    static func signature(_ counts: [String: Int]) -> String {
        counts.filter { $0.value > 0 }
            .map { "\($0.key)=\($0.value)" }
            .sorted()
            .joined(separator: ",")
    }

    final class Coordinator: NSObject {
        weak var view: SCNView?
        var earth = SCNNode()
        var cameraNode: SCNNode?
        var signature = ""
        var onTap: () -> Void = {}

        private var link: CADisplayLink?
        private var lastTime: CFTimeInterval = 0
        private var dragging = false
        private var rotLon: Float = -70     // 初始面向亚洲
        private var rotLat: Float = 16
        private var zoom: CGFloat = 2.9

        func start() {
            let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
            l.add(to: .main, forMode: .common)
            link = l
            applyRotation()
        }

        func stop() {
            link?.invalidate()
            link = nil
        }

        @objc func tick(_ l: CADisplayLink) {
            let dt = lastTime == 0 ? 0 : l.timestamp - lastTime
            lastTime = l.timestamp
            if !dragging && dt > 0 && dt < 0.2 {
                rotLon += Float(dt) * 5.5
            }
            applyRotation()
        }

        private func applyRotation() {
            earth.eulerAngles = SCNVector3(x: rotLat * Float.pi / 180, y: rotLon * Float.pi / 180, z: 0)
        }

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            guard let view = view else { return }
            let t = g.translation(in: view)
            switch g.state {
            case .began:
                dragging = true
            case .changed:
                rotLon += Float(t.x) * 0.32
                rotLat = max(-68, min(68, rotLat + Float(t.y) * 0.28))
                applyRotation()
                g.setTranslation(.zero, in: view)
            default:
                dragging = false
            }
        }

        @objc func handlePinch(_ g: UIPinchGestureRecognizer) {
            guard g.state == .changed else { return }
            zoom = max(2.62, min(4.8, zoom / g.scale))
            g.scale = 1
            cameraNode?.position = SCNVector3(x: 0, y: 0, z: Float(zoom))
        }

        @objc func handleTap(_ g: UITapGestureRecognizer) {
            if g.state == .ended { onTap() }
        }
    }
}

/// 把世界板块按到访次数绘制成一张等距圆柱投影的球面贴图
enum GlobeTexture {

    static func render(counts: [String: Int]) -> UIImage? {
        guard let world = GeoStore.shared.level("world") else { return nil }
        let w: CGFloat = 1800
        let h: CGFloat = 900
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = true
        let size = CGSize(width: w, height: h)

        return UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            let cg = ctx.cgContext
            let rgb = CGColorSpaceCreateDeviceRGB()

            // 海洋
            let seaColors = [
                UIColor(hex: 0xD8E8FF).cgColor,
                UIColor(hex: 0xE6DFFF).cgColor,
                UIColor(hex: 0xFFE4EF).cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: rgb, colors: seaColors, locations: [0, 0.55, 1]) {
                cg.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])
            }

            // 经纬网
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.42).cgColor)
            cg.setLineWidth(0.9)
            for lon in stride(from: -180.0, through: 180.0, by: 20.0) {
                let x = CGFloat(lon + 180) / 360 * w
                cg.move(to: CGPoint(x: x, y: 0))
                cg.addLine(to: CGPoint(x: x, y: h))
            }
            for lat in stride(from: -60.0, through: 60.0, by: 20.0) {
                let y = CGFloat(90 - lat) / 180 * h
                cg.move(to: CGPoint(x: 0, y: y))
                cg.addLine(to: CGPoint(x: w, y: y))
            }
            cg.strokePath()

            // 未点亮的陆地
            let landPath = CGMutablePath()
            for r in world.regions {
                landPath.addPath(regionPath(r, w: w, h: h))
            }
            cg.addPath(landPath)
            cg.setFillColor(UIColor(hex: 0xECE6F5).cgColor)
            cg.fillPath(using: .evenOdd)

            // 点亮的板块：次数越多颜色越深
            let lit = world.regions
                .filter { (counts[$0.id] ?? 0) > 0 }
                .sorted { (counts[$0.id] ?? 0) < (counts[$1.id] ?? 0) }
            for r in lit {
                let c = min(5, counts[r.id] ?? 0)
                cg.addPath(regionPath(r, w: w, h: h))
                cg.setFillColor(UIColor(hex: Palette.pinkHex(c)).cgColor)
                cg.fillPath(using: .evenOdd)
            }

            // 国界线
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.92).cgColor)
            cg.setLineWidth(1.1)
            cg.setLineJoin(.round)
            for r in world.regions {
                cg.addPath(regionPath(r, w: w, h: h))
                cg.strokePath()
            }

            // 极地柔光
            let polar = [UIColor.white.withAlphaComponent(0.4).cgColor, UIColor.white.withAlphaComponent(0).cgColor] as CFArray
            if let g2 = CGGradient(colorsSpace: rgb, colors: polar, locations: [0, 1]) {
                cg.drawLinearGradient(g2, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 110), options: [])
                cg.drawLinearGradient(g2, start: CGPoint(x: 0, y: h), end: CGPoint(x: 0, y: h - 90), options: [])
            }
        }
    }

    private static func regionPath(_ region: GeoRegion, w: CGFloat, h: CGFloat) -> CGPath {
        let path = CGMutablePath()
        for poly in region.polygons {
            for ring in poly where ring.count >= 3 {
                for (i, c) in ring.enumerated() {
                    let pt = CGPoint(
                        x: CGFloat(c.longitude + 180) / 360 * w,
                        y: CGFloat(90 - c.latitude) / 180 * h
                    )
                    if i == 0 {
                        path.move(to: pt)
                    } else {
                        path.addLine(to: pt)
                    }
                }
                path.closeSubpath()
            }
        }
        return path
    }
}
