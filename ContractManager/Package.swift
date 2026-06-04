// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ContractManager",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "ContractManager", targets: ["ContractManager"])
    ],
    dependencies: [
    ],
    targets: [
        .executableTarget(
            name: "ContractManager",
            path: "ContractManager"
        )
    ]
)
