import CoreGraphics
import Foundation

/// Turns a smoothed stroke into a fillable ribbon shape whose width responds
/// to pencil pressure and drawing speed, the way a real brush or pen does.
///
/// Two effects are modeled, and both matter for the stroke to feel natural
/// rather than mechanical:
/// - Higher pressure makes the mark wider, the way pressing harder with a
///   real brush spreads more bristle across the surface.
/// - Moving faster tapers the mark narrower, the way a fast flick with a
///   real pen puts down less ink than a slow, deliberate stroke.
public enum StrokeGeometry {
    public struct WidthProfile: Sendable {
        public let minWidth: Double
        public let maxWidth: Double
        /// How strongly velocity tapers the stroke, from 0 (pressure only)
        /// to 1 (a fast stroke can taper all the way to minWidth).
        public let velocityInfluence: Double

        public init(minWidth: Double = 2, maxWidth: Double = 24, velocityInfluence: Double = 0.6) {
            self.minWidth = minWidth
            self.maxWidth = maxWidth
            self.velocityInfluence = velocityInfluence
        }
    }

    /// Per-point width, in the same units as the stroke's coordinates.
    public static func widths(for points: [StrokePoint], profile: WidthProfile = WidthProfile()) -> [Double] {
        guard !points.isEmpty else { return [] }
        let speeds = velocities(for: points)
        let maxSpeed = speeds.max() ?? 0

        return points.indices.map { i in
            let pressureWidth = profile.minWidth + (profile.maxWidth - profile.minWidth) * points[i].pressure
            guard maxSpeed > 0 else { return pressureWidth }
            let speedRatio = speeds[i] / maxSpeed
            let taper = 1 - (speedRatio * profile.velocityInfluence)
            return max(profile.minWidth, pressureWidth * taper)
        }
    }

    /// A closed polygon path: the stroke's centerline offset left and right
    /// by half its width at each point, the same construction a real brush
    /// engine uses to turn a 1D stroke into a fillable 2D mark.
    public static func ribbonPath(for points: [StrokePoint], profile: WidthProfile = WidthProfile()) -> CGPath {
        let path = CGMutablePath()
        guard points.count >= 2 else { return path }

        let pointWidths = widths(for: points, profile: profile)
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        left.reserveCapacity(points.count)
        right.reserveCapacity(points.count)

        for i in points.indices {
            let direction = tangent(at: i, in: points)
            let normal = CGVector(dx: -direction.dy, dy: direction.dx)
            let half = pointWidths[i] / 2
            let center = CGPoint(x: points[i].x, y: points[i].y)
            left.append(CGPoint(x: center.x + normal.dx * half, y: center.y + normal.dy * half))
            right.append(CGPoint(x: center.x - normal.dx * half, y: center.y - normal.dy * half))
        }

        path.addLines(between: left)
        path.addLines(between: right.reversed())
        path.closeSubpath()
        return path
    }

    static func velocities(for points: [StrokePoint]) -> [Double] {
        guard points.count >= 2 else { return points.map { _ in 0 } }
        var result: [Double] = [0]
        for i in 1..<points.count {
            let dx = points[i].x - points[i - 1].x
            let dy = points[i].y - points[i - 1].y
            let dt = max(points[i].timestamp - points[i - 1].timestamp, 0.0001)
            result.append((dx * dx + dy * dy).squareRoot() / dt)
        }
        return result
    }

    static func tangent(at index: Int, in points: [StrokePoint]) -> CGVector {
        let prev = points[max(0, index - 1)]
        let next = points[min(points.count - 1, index + 1)]
        let dx = next.x - prev.x
        let dy = next.y - prev.y
        let length = (dx * dx + dy * dy).squareRoot()
        guard length > 0 else { return CGVector(dx: 1, dy: 0) }
        return CGVector(dx: dx / length, dy: dy / length)
    }
}
