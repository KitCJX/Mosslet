// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Mosslet", platforms: [.macOS(.v14)],
    products: [
        .library(name: "PetLife", targets: ["PetLife"]),
        .executable(name: "Mosslet", targets: ["Mosslet"]),
        .executable(name: "mossletctl", targets: ["MossletCLI"]),
    ],
    targets: [
        .target(name: "PetLife"),
        .executableTarget(name: "Mosslet", dependencies: ["PetLife"], resources: [.copy("Art")]),
        .executableTarget(name: "MossletCLI", dependencies: ["PetLife"], resources: [.copy("server.py")]),
        .testTarget(name: "MossletTests", dependencies: ["Mosslet", "PetLife"]),
        .testTarget(name: "PetLifeTests", dependencies: ["PetLife"]),
    ]
)
