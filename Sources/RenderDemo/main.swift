import BrushStrokeKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

func drawLabel(_ text: String, in context: CGContext, at point: CGPoint) {
    let font = CTFontCreateWithName("Helvetica" as CFString, 15, nil)
    let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(red: 0.15, green: 0.2, blue: 0.32, alpha: 1),
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    context.textPosition = point
    CTLineDraw(line, context)
}

// Renders a handful of synthetic strokes to a PNG so the brush geometry in
// BrushStrokeKit can be checked visually, not just asserted in unit tests.
// This is a plain CoreGraphics command line tool on purpose: it exercises the
// exact same StrokeSmoother and StrokeGeometry code the iOS demo app uses,
// with no UIKit or simulator required to see the output.

func syntheticWave(pointCount: Int, amplitude: Double, frequency: Double, pressureCurve: (Double) -> Double, speedCurve: (Double) -> Double) -> [StrokePoint] {
    (0..<pointCount).map { i in
        let t = Double(i) / Double(pointCount - 1)
        let x = 40 + t * 720
        let y = 750 + sin(t * frequency * .pi * 2) * amplitude
        let pressure = pressureCurve(t)
        let timestamp = speedCurve(t)
        return StrokePoint(x: x, y: y, pressure: pressure, timestamp: timestamp)
    }
}

let strokes: [(name: String, points: [StrokePoint], yOffset: Double)] = [
    (
        "steady pressure, steady speed",
        syntheticWave(pointCount: 40, amplitude: 60, frequency: 1.5, pressureCurve: { _ in 0.5 }, speedCurve: { $0 * 1.0 }),
        0
    ),
    (
        "pressure ramps up then down (natural brush stroke)",
        syntheticWave(pointCount: 40, amplitude: 40, frequency: 1.0, pressureCurve: { t in sin(t * .pi) }, speedCurve: { $0 * 1.0 }),
        -300
    ),
    (
        "fast flick, tapers at speed (independent of pressure)",
        syntheticWave(pointCount: 40, amplitude: 20, frequency: 2.5, pressureCurve: { _ in 0.7 }, speedCurve: { t in t * 0.25 }),
        -600
    ),
]

let width = 800
let height = 900
let colorSpace = CGColorSpaceCreateDeviceRGB()
guard let context = CGContext(
    data: nil,
    width: width,
    height: height,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("could not create bitmap context")
}

context.setFillColor(CGColor(red: 0.98, green: 0.97, blue: 0.95, alpha: 1))
context.fill(CGRect(x: 0, y: 0, width: width, height: height))

for stroke in strokes {
    let smoothed = StrokeSmoother.smooth(stroke.points, samplesPerSegment: 10)
    let path = StrokeGeometry.ribbonPath(for: smoothed, profile: .init(minWidth: 3, maxWidth: 34, velocityInfluence: 0.7))

    context.saveGState()
    context.translateBy(x: 0, y: stroke.yOffset)
    context.setFillColor(CGColor(red: 0.15, green: 0.2, blue: 0.32, alpha: 0.92))
    context.addPath(path)
    context.fillPath()
    drawLabel(stroke.name, in: context, at: CGPoint(x: 40, y: 650))
    context.restoreGState()
}

guard let image = context.makeImage() else {
    fatalError("could not render image")
}

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "brush_strokes_demo.png"
let url = URL(fileURLWithPath: outputPath)
guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("could not create image destination")
}
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else {
    fatalError("could not write PNG")
}

print("Wrote \(outputPath)")
