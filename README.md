# BrushStrokeKit

A small Swift package that turns raw touch or Apple Pencil samples into a smooth, variable width brush stroke, the kind of problem behind any natural drawing app.

I built this for one reason: I was applying for the iOS Engineering Manager role at Procreate, a role that explicitly asks for 40 to 60 percent hands on coding time in Swift, at a company built entirely around getting this exact problem right. Talking about my Swift background in a cover letter felt like the wrong way to make that case. Writing the actual algorithm felt like the right one.

This is not a Procreate clone and isn't affiliated with Procreate in any way. It's a focused study of one problem their product is famous for solving well.

## What it does

Raw input samples from a finger or stylus are sparse and jittery. Two things need to happen before they look like a real mark on a page:

1. **Smoothing.** `StrokeSmoother` uses centripetal Catmull-Rom interpolation to turn a handful of raw points into a dense, smooth curve. Catmull-Rom was the deliberate choice over a Bezier fit: it passes exactly through every original sample rather than approximating them, which matters because a smoothed line that doesn't track the input point for point reads as lag under a pencil.

2. **Variable width geometry.** `StrokeGeometry` turns the smoothed centerline into a fillable ribbon shape, offsetting each point perpendicular to the direction of travel by half the stroke's width at that point. Width itself responds to two things at once, the way a real brush does: higher pressure widens the mark, and faster movement tapers it, independent of pressure.

```
brush_strokes_demo.png
```

That image is rendered straight from the package (`swift run RenderDemo`), not mocked up separately. Three synthetic strokes: constant pressure and speed, a natural pressure ramp up and down, and a fast flick, each one visibly shaped by the width model above.

## Project layout

- `Sources/BrushStrokeKit` — the actual algorithm. Pure Swift, no UIKit dependency, runs on iOS or macOS.
- `Sources/RenderDemo` — a macOS command line tool that renders sample strokes to PNG using CoreGraphics, for checking the geometry visually without needing a simulator.
- `Tests/BrushStrokeKitTests` — unit tests, including a collinearity invariant (straight line input must stay straight after smoothing), an exact pass through original points check, and performance benchmarks for both smoothing and geometry generation on a 1000 point stroke.
- `Demo/` — a minimal SwiftUI iOS app (project generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) from `Demo/project.yml`) that wires a real `UIView` capturing touch and pencil input straight into the package, with no drawing framework in between.

## Running it

```
swift test                          # runs all unit tests, including performance benchmarks
swift run RenderDemo out.png        # renders the demo image above
cd Demo && xcodegen generate        # generates BrushStrokeDemo.xcodeproj
open Demo/BrushStrokeDemo.xcodeproj # build and run on a simulator or a real iPad with Apple Pencil
```

The iOS demo has been built and launched on an iPad Pro simulator as part of putting this together. Drawing an actual stroke with a mouse in the simulator, or a finger and Pencil on a real device, is best checked by hand rather than screenshotted here.

## What I'd do next

Two things I didn't have time for before applying, but would be the natural next steps: pencil azimuth and altitude (tilt) affecting stroke shape the way a real nib does, and a second width model based on `Rust` or `C` for a head to head performance comparison against the Swift implementation, in the spirit of the "alternate paradigms to Swift" interest mentioned in the job posting.
