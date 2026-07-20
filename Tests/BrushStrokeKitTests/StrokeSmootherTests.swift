import XCTest
@testable import BrushStrokeKit

final class StrokeSmootherTests: XCTestCase {
    func testSmoothingProducesMorePointsThanInput() {
        let input = [
            StrokePoint(x: 0, y: 0, pressure: 0.5, timestamp: 0),
            StrokePoint(x: 10, y: 10, pressure: 0.5, timestamp: 0.01),
            StrokePoint(x: 20, y: 0, pressure: 0.5, timestamp: 0.02),
        ]
        let smoothed = StrokeSmoother.smooth(input, samplesPerSegment: 8)
        XCTAssertGreaterThan(smoothed.count, input.count)
    }

    func testCollinearInputStaysCollinearAfterSmoothing() {
        // Catmull-Rom is a linear blend of its four control points, so
        // feeding it points on a straight line must not introduce curvature.
        let input = (0...5).map {
            StrokePoint(x: Double($0) * 10, y: Double($0) * 10, pressure: 0.5, timestamp: Double($0) * 0.01)
        }
        let smoothed = StrokeSmoother.smooth(input, samplesPerSegment: 6)

        for point in smoothed {
            XCTAssertEqual(point.x, point.y, accuracy: 0.0001)
        }
    }

    func testSmoothingPassesThroughOriginalPoints() {
        // At t = 0 each segment's interpolation must equal its own p1,
        // meaning the original samples survive smoothing exactly, not
        // just approximately, since drawing input must never appear to lag.
        let input = [
            StrokePoint(x: 0, y: 0, pressure: 0.2, timestamp: 0),
            StrokePoint(x: 5, y: 15, pressure: 0.8, timestamp: 0.01),
            StrokePoint(x: 20, y: 5, pressure: 0.4, timestamp: 0.02),
        ]
        let smoothed = StrokeSmoother.smooth(input, samplesPerSegment: 4)

        XCTAssertEqual(smoothed.first, input.first)
        for original in input.dropFirst().dropLast() {
            XCTAssertTrue(smoothed.contains { abs($0.x - original.x) < 0.0001 && abs($0.y - original.y) < 0.0001 })
        }
    }

    func testTooFewPointsPassesThroughUnchanged() {
        let single = [StrokePoint(x: 1, y: 1, pressure: 1, timestamp: 0)]
        XCTAssertEqual(StrokeSmoother.smooth(single), single)
    }

    func testSmoothingLargeStrokePerformance() {
        let input = (0..<1000).map {
            StrokePoint(x: Double($0), y: sin(Double($0) / 20) * 50, pressure: 0.5, timestamp: Double($0) * 0.001)
        }
        measure {
            _ = StrokeSmoother.smooth(input, samplesPerSegment: 8)
        }
    }
}
