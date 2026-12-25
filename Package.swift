// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tuck",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Tuck", targets: ["Tuck"])],
    targets: [
        // The rules. No windows, no clipboard, no security chip.
        .target(name: "TuckCore"),
        // Talks to macOS.
        .target(name: "TuckMac", dependencies: ["TuckCore"]),
        // The screens, and a controller for each journey.
        .target(name: "TuckApp", dependencies: ["TuckCore", "TuckMac"]),
        // Starts the app.
        .executableTarget(name: "Tuck", dependencies: ["TuckApp"]),
        // Draws every screen to image files. Shows nothing.
        .executableTarget(name: "Pictures", dependencies: ["TuckApp"]),
        .testTarget(name: "TuckTests", dependencies: ["TuckCore", "TuckMac"]),
    ],
    swiftLanguageModes: [.v5]
)
