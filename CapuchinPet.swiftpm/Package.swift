// swift-tools-version: 5.6
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "CapuchinPet",
    platforms: [.iOS("16.0")],
    products: [
        .iOSApplication(
            name: "CapuchinPet",
            targets: ["AppModule"],
            bundleIdentifier: "com.example.capuchinpet",
            displayVersion: "1.0",
            bundleVersion: "1",
            accentColor: .presetColor(.purple),
            supportedDeviceFamilies: [.pad, .phone],
            supportedInterfaceOrientations: [.portrait],
            capabilities: [.outgoingNetworkConnections()]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "."
        )
    ]
)
