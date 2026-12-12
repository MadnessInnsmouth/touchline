// swift-tools-version:5.10
import PackageDescription

// The league server runs the game's own match engine: `Sources/TouchlineServer/Game`
// links to the app's Models, Engine, Data and Persistence folders, so a match
// on the server is played by exactly the same code as a match on the phone.
let package = Package(
    name: "TouchlineServer",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.0.0"),
        .package(url: "https://github.com/apple/swift-nio.git", from: "2.60.0"),
    ],
    targets: [
        .executableTarget(
            name: "TouchlineServer",
            dependencies: [
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "NIOCore", package: "swift-nio"),
            ],
            path: "Sources/TouchlineServer",
            // SaveBackup uses Apple-only security-scoped bookmarks.
            exclude: ["Game/Data/Resources", "Game/Persistence/SaveBackup.swift"]
        ),
        .testTarget(
            name: "TouchlineServerTests",
            dependencies: ["TouchlineServer"],
            path: "Tests/TouchlineServerTests"
        ),
    ]
)
