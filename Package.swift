// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CapacitorSecureSession",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "CapacitorSecureSession",
            targets: ["SecureSessionPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0")
    ],
    targets: [
        .target(
            name: "SecureSessionPlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor")
            ],
            path: "ios/Sources/SecureSessionPlugin"),
        .testTarget(
            name: "SecureSessionPluginTests",
            dependencies: ["SecureSessionPlugin"],
            path: "ios/Tests/SecureSessionPluginTests")
    ]
)
