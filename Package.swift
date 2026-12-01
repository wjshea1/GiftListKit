// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "GiftListKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "GiftListKit", targets: ["GiftListKit"]),
    ],
    targets: [
        .target(name: "GiftListKit"),
        .testTarget(name: "GiftListKitTests", dependencies: ["GiftListKit"]),
    ]
)
