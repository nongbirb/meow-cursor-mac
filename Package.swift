// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MeowCursor",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "MeowCursor", targets: ["MeowCursor"]),
        .library(name: "MeowCursorCore", targets: ["MeowCursorCore"])
    ],
    targets: [
        .target(
            name: "MeowCursorCore",
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("Metal"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("AudioToolbox"),
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("SwiftUI")
            ]
        ),
        .executableTarget(
            name: "MeowCursor",
            dependencies: ["MeowCursorCore"]
        ),
        .testTarget(
            name: "MeowCursorTests",
            dependencies: ["MeowCursorCore"]
        )
    ]
)
