// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "BrushStrokeKit",
    platforms: [
        .iOS(.v16),
        .macOS(.v13),
    ],
    products: [
        .library(name: "BrushStrokeKit", targets: ["BrushStrokeKit"]),
        .executable(name: "RenderDemo", targets: ["RenderDemo"]),
    ],
    targets: [
        .target(name: "BrushStrokeKit"),
        .executableTarget(name: "RenderDemo", dependencies: ["BrushStrokeKit"]),
        .testTarget(name: "BrushStrokeKitTests", dependencies: ["BrushStrokeKit"]),
    ]
)
