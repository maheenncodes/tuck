// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tuck",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Tuck", targets: ["Tuck"])],
    targets: [
        // Rules and storage. No windows.
        .target(name: "TuckCore"),
        // Windows and views, plus the controller that joins them to TuckCore.
        .target(name: "TuckUI", dependencies: ["TuckCore"]),
        // The app itself: only starts TuckUI.
        .executableTarget(name: "Tuck", dependencies: ["TuckUI"]),
        // Draws every screen to image files. Creates no windows and shows nothing.
        .executableTarget(name: "Pictures", dependencies: ["TuckUI", "TuckCore"]),
        .testTarget(name: "TuckCoreTests", dependencies: ["TuckCore"]),
    ],
    swiftLanguageModes: [.v5]
)
