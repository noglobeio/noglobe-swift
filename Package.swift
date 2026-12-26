// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Noglobe",
    platforms: [.macOS(.v12), .iOS(.v15)],
    products: [.library(name: "Noglobe", targets: ["Noglobe"])],
    targets: [
        .target(name: "Noglobe"),
        .testTarget(name: "NoglobeTests", dependencies: ["Noglobe"]),
    ]
)
