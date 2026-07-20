import Foundation

/// Turns a sparse, jittery polyline of raw input samples into a dense,
/// smooth curve using centripetal Catmull-Rom interpolation.
///
/// Raw touch and pencil samples arrive at whatever rate the input hardware
/// polls at, and always carry some jitter. Drawing them as straight line
/// segments between raw points looks visibly faceted at any reasonable
/// zoom level. Catmull-Rom interpolation passes exactly through every
/// original point (unlike a Bezier fit, which only approximates them),
/// which matters here: a smoothed stroke that doesn't track the input
/// point for point feels like lag to the person holding the pencil.
public enum StrokeSmoother {
    /// - Parameter samplesPerSegment: how many interpolated points to emit
    ///   between each pair of raw points. Higher values produce a smoother
    ///   curve at the cost of more points to render.
    public static func smooth(_ points: [StrokePoint], samplesPerSegment: Int = 8) -> [StrokePoint] {
        guard points.count >= 2, samplesPerSegment >= 1 else { return points }

        var padded = points
        padded.insert(points[0], at: 0)
        padded.append(points[points.count - 1])

        var result: [StrokePoint] = []
        result.reserveCapacity(points.count * samplesPerSegment)

        for i in 1..<(padded.count - 2) {
            let p0 = padded[i - 1]
            let p1 = padded[i]
            let p2 = padded[i + 1]
            let p3 = padded[i + 2]

            for sample in 0..<samplesPerSegment {
                let t = Double(sample) / Double(samplesPerSegment)
                result.append(interpolate(p0: p0, p1: p1, p2: p2, p3: p3, t: t))
            }
        }

        result.append(padded[padded.count - 2])
        return result
    }

    private static func interpolate(p0: StrokePoint, p1: StrokePoint, p2: StrokePoint, p3: StrokePoint, t: Double) -> StrokePoint {
        let t2 = t * t
        let t3 = t2 * t

        func catmullRom(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
            0.5 * ((2 * b)
                + (-a + c) * t
                + (2 * a - 5 * b + 4 * c - d) * t2
                + (-a + 3 * b - 3 * c + d) * t3)
        }

        let x = catmullRom(p0.x, p1.x, p2.x, p3.x)
        let y = catmullRom(p0.y, p1.y, p2.y, p3.y)
        let pressure = min(max(catmullRom(p0.pressure, p1.pressure, p2.pressure, p3.pressure), 0), 1)
        let timestamp = p1.timestamp + (p2.timestamp - p1.timestamp) * t

        return StrokePoint(x: x, y: y, pressure: pressure, timestamp: timestamp)
    }
}
