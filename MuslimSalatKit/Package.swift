// swift-tools-version: 5.10
import PackageDescription

// MuslimSalatKit: times, rules, cache and scheduling, with no UI, so a watch app can share it.
// MuslimSalatUI: the look shared by the app and its widgets.
let package = Package(
    name: "MuslimSalatKit",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .watchOS(.v10), .macOS(.v14)],
    products: [
        .library(name: "MuslimSalatKit", targets: ["MuslimSalatKit"]),
        .library(name: "MuslimSalatUI", targets: ["MuslimSalatUI"]),
    ],
    targets: [
        .target(name: "MuslimSalatKit"),
        .target(name: "MuslimSalatUI", dependencies: ["MuslimSalatKit"], resources: [.copy("Resources/Layers")]),
        .testTarget(name: "MuslimSalatKitTests", dependencies: ["MuslimSalatKit"]),
    ]
)
