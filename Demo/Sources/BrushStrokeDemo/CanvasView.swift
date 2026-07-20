import BrushStrokeKit
import SwiftUI
import UIKit

/// A minimal drawing surface that turns raw touch and Apple Pencil input into
/// BrushStrokeKit strokes as they're drawn.
///
/// This is deliberately plain UIKit rather than SwiftUI's Canvas or PencilKit:
/// the point of this demo is to show BrushStrokeKit's smoothing and variable
/// width geometry driving real touch input end to end, not to lean on a
/// higher level drawing framework that would do that work itself.
final class StrokeCanvasView: UIView {
    private var currentPoints: [StrokePoint] = []
    private var committedLayers: [CAShapeLayer] = []
    private let liveLayer = CAShapeLayer()

    private let widthProfile = StrokeGeometry.WidthProfile(minWidth: 2, maxWidth: 22, velocityInfluence: 0.65)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.98, green: 0.97, blue: 0.95, alpha: 1)
        liveLayer.fillColor = UIColor(red: 0.15, green: 0.2, blue: 0.32, alpha: 0.92).cgColor
        layer.addSublayer(liveLayer)
        isMultipleTouchEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        currentPoints = [strokePoint(from: touch)]
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        for coalesced in event?.coalescedTouches(for: touch) ?? [touch] {
            currentPoints.append(strokePoint(from: coalesced))
        }
        renderLiveStroke()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        commitCurrentStroke()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        currentPoints.removeAll()
        liveLayer.path = nil
    }

    func clear() {
        committedLayers.forEach { $0.removeFromSuperlayer() }
        committedLayers.removeAll()
        currentPoints.removeAll()
        liveLayer.path = nil
    }

    private func strokePoint(from touch: UITouch) -> StrokePoint {
        let point = touch.location(in: self)
        // A finger reports force as 0, since it has no pressure sensing. Fall
        // back to a fixed mid pressure so finger drawing still looks like a
        // deliberate mark rather than the thinnest possible line.
        let normalizedForce = touch.maximumPossibleForce > 0 ? touch.force / touch.maximumPossibleForce : 0
        let pressure = normalizedForce > 0 ? min(max(normalizedForce, 0), 1) : 0.5
        return StrokePoint(x: point.x, y: point.y, pressure: pressure, timestamp: touch.timestamp)
    }

    private func renderLiveStroke() {
        guard currentPoints.count >= 2 else { return }
        let smoothed = StrokeSmoother.smooth(currentPoints, samplesPerSegment: 6)
        liveLayer.path = StrokeGeometry.ribbonPath(for: smoothed, profile: widthProfile)
    }

    private func commitCurrentStroke() {
        guard currentPoints.count >= 2 else {
            currentPoints.removeAll()
            liveLayer.path = nil
            return
        }
        let smoothed = StrokeSmoother.smooth(currentPoints, samplesPerSegment: 10)
        let path = StrokeGeometry.ribbonPath(for: smoothed, profile: widthProfile)

        let committedLayer = CAShapeLayer()
        committedLayer.path = path
        committedLayer.fillColor = UIColor(red: 0.15, green: 0.2, blue: 0.32, alpha: 0.92).cgColor
        layer.insertSublayer(committedLayer, below: liveLayer)
        committedLayers.append(committedLayer)

        currentPoints.removeAll()
        liveLayer.path = nil
    }
}

struct StrokeCanvasRepresentable: UIViewRepresentable {
    final class Coordinator {
        weak var canvasView: StrokeCanvasView?
    }

    @Binding var clearTrigger: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> StrokeCanvasView {
        let view = StrokeCanvasView()
        context.coordinator.canvasView = view
        return view
    }

    func updateUIView(_ uiView: StrokeCanvasView, context: Context) {
        if clearTrigger {
            uiView.clear()
            DispatchQueue.main.async { clearTrigger = false }
        }
    }
}
