// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "StationCoachCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v13),
    ],
    products: [
        .library(name: "StationCoachCore", targets: ["StationCoachCore"]),
    ],
    targets: [
        .target(name: "StationCoachCore"),
        .testTarget(
            name: "StationCoachCoreTests",
            dependencies: ["StationCoachCore"]
        ),
    ]
)
