import XCTest
@testable import BrushStrokeKit

final class StrokeGeometryTests: XCTestCase {
    func testHigherPressureProducesWiderStroke() {
        let light = [
            StrokePoint(x: 0, y: 0, pressure: 0.1, timestamp: 0),
            StrokePoint(x: 100, y: 0, pressure: 0.1, timestamp: 1),
        ]
        let heavy = [
            StrokePoint(x: 0, y: 0, pressure: 0.9, timestamp: 0),
            StrokePoint(x: 100, y: 0, pressure: 0.9, timestamp: 1),
        ]

        let lightWidths = StrokeGeometry.widths(for: light)
        let heavyWidths = StrokeGeometry.widths(for: heavy)

        XCTAssertLessThan(lightWidths[0], heavyWidths[0])
    }

    func testFasterMovementTapersWidth() {
        // Same distance, less time for the second point, so it moves faster
        // and should taper narrower than an identical, slower stroke.
        let slow = [
            StrokePoint(x: 0, y: 0, pressure: 0.5, timestamp: 0),
            StrokePoint(x: 10, y: 0, pressure: 0.5, timestamp: 1.0),
        ]
        let fast = [
            StrokePoint(x: 0, y: 0, pressure: 0.5, timestamp: 0),
            StrokePoint(x: 10, y: 0, pressure: 0.5, timestamp: 0.05),
        ]

        let slowWidths = StrokeGeometry.widths(for: slow)
        let fastWidths = StrokeGeometry.widths(for: fast)

        XCTAssertLessThanOrEqual(fastWidths[1], slowWidths[1])
    }

    func testRibbonPathIsNonEmptyForAValidStroke() {
        let points = [
            StrokePoint(x: 0, y: 0, pressure: 0.5, timestamp: 0),
            StrokePoint(x: 50, y: 50, pressure: 0.8, timestamp: 0.1),
            StrokePoint(x: 100, y: 0, pressure: 0.3, timestamp: 0.2),
        ]
        let path = StrokeGeometry.ribbonPath(for: points)
        XCTAssertFalse(path.isEmpty)
        XCTAssertGreaterThan(path.boundingBox.width, 0)
        XCTAssertGreaterThan(path.boundingBox.height, 0)
    }

    func testRibbonPathIsEmptyForASinglePoint() {
        let path = StrokeGeometry.ribbonPath(for: [StrokePoint(x: 0, y: 0, pressure: 1, timestamp: 0)])
        XCTAssertTrue(path.isEmpty)
    }

    func testGeometryPerformanceOnASmoothedStroke() {
        let raw = (0..<200).map {
            StrokePoint(x: Double($0) * 3, y: sin(Double($0) / 15) * 40, pressure: 0.5, timestamp: Double($0) * 0.002)
        }
        let smoothed = StrokeSmoother.smooth(raw, samplesPerSegment: 8)
        measure {
            _ = StrokeGeometry.ribbonPath(for: smoothed)
        }
    }
}
