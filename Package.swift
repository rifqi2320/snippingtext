// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SnippingText",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "SnippingText", targets: ["SnippingText"])
    ],
    targets: [
        .executableTarget(
            name: "SnippingText",
            path: "Sources/SnippingText"
        )
    ]
)
