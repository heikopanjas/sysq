// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "sysq",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(name: "sysq", targets: ["sysq"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0")
    ],
    targets: [
        .systemLibrary(name: "CIOReport", path: "Sources/CIOReport"),
        .target(name: "SysqCore", dependencies: ["CIOReport"]),
        .executableTarget(
            name: "sysq",
            dependencies: [
                "SysqCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ]
        ),
        .testTarget(name: "SysqTests", dependencies: ["SysqCore", "sysq"], resources: [.copy("Fixtures")])
    ],
    swiftLanguageModes: [.v6]
)
