// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AutoSleep",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "AutoSleep",
            path: "Sources/AutoSleep",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement"),
            ]
        )
    ]
)
