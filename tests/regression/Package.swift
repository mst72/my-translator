// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RegressionTests",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "RegressionCore", targets: ["RegressionCore"])
    ],
    targets: [
        .target(
            name: "RegressionCore",
            path: "Sources/RegressionCore"
        ),
        .testTarget(
            name: "RegressionCoreTests",
            dependencies: ["RegressionCore"],
            path: "Tests/RegressionCoreTests"
        )
    ]
)
