// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Shoalstrike",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "FleetCore"),
        .executableTarget(
            name: "Shoalstrike",
            dependencies: ["FleetCore"],
            exclude: ["PrivacyInfo.xcprivacy"]
        ),
        .testTarget(
            name: "FleetCoreTests",
            dependencies: ["FleetCore"]
        )
    ]
)
