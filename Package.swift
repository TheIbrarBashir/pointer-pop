// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PointerPop",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "PointerPop", targets: ["PointerPop"]),
    ],
    targets: [
        // Pure logic (no AppKit): shake detection. Unit-tested.
        .target(name: "PointerPopCore"),
        .testTarget(
            name: "PointerPopCoreTests",
            dependencies: ["PointerPopCore"]
        ),
        // The menu-bar app: overlay window, zoom animation, settings.
        .executableTarget(
            name: "PointerPop",
            dependencies: ["PointerPopCore"]
        ),
    ]
)
