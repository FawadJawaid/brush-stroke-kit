import Foundation

/// A single raw sample from a drawing input device: finger, mouse, or stylus.
///
/// `pressure` is expected in the 0...1 range. Devices without pressure sensing
/// (a finger, a mouse) should report a constant value, typically 1.0, rather
/// than omit it, so the width model in ``StrokeGeometry`` behaves the same
/// regardless of input source.
public struct StrokePoint: Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let pressure: Double
    public let timestamp: TimeInterval

    public init(x: Double, y: Double, pressure: Double, timestamp: TimeInterval) {
        self.x = x
        self.y = y
        self.pressure = pressure
        self.timestamp = timestamp
    }
}
