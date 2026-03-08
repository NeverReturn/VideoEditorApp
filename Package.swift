// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VideoEditorApp",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "VideoEditorApp",
            targets: ["VideoEditorApp"]),
    ],
    dependencies: [
        // Kingfisher for image caching (optional)
        // .package(url: "https://github.com/onevcat/Kingfisher.git", from: "7.0.0"),
    ],
    targets: [
        .target(
            name: "VideoEditorApp",
            dependencies: []),
        .testTarget(
            name: "VideoEditorAppTests",
            dependencies: ["VideoEditorApp"]),
    ]
)