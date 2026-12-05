// swift-tools-version: 6.0
import PackageDescription

/// Argonaut: a keyboard launcher whose phrases live in a text file.
///
/// Layers, each depending only on the ones before it, so the compiler keeps them apart:
/// ArgonautConfig reads the phrases file into a vocabulary of verbs and targets; ArgonautMatch resolves
/// typed text against it and ranks what could come next; ArgonautLaunch performs what a phrase resolves
/// to. The `argonaut` CLI puts them in a terminal, and ArgonautApp puts them behind a hotkey.
let package = Package(
    name: "Argonaut",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "argonaut", targets: ["argonaut"]),
        .executable(name: "ArgonautApp", targets: ["ArgonautApp"]),
        .library(name: "ArgonautConfig", targets: ["ArgonautConfig"]),
        .library(name: "ArgonautMatch", targets: ["ArgonautMatch"]),
        .library(name: "ArgonautLaunch", targets: ["ArgonautLaunch"])
    ],
    targets: [
        // Each module's README is its page, which SwiftLucid reads and the build leaves out.
        .target(name: "ArgonautConfig", exclude: ["README.md"]),
        .target(name: "ArgonautMatch", dependencies: ["ArgonautConfig"], exclude: ["README.md"]),
        .target(name: "ArgonautLaunch", dependencies: ["ArgonautMatch"], exclude: ["README.md"]),
        .executableTarget(
            name: "argonaut",
            dependencies: ["ArgonautConfig", "ArgonautMatch", "ArgonautLaunch"],
            exclude: ["README.md"]
        ),
        .executableTarget(
            name: "ArgonautApp",
            dependencies: ["ArgonautConfig", "ArgonautMatch", "ArgonautLaunch"],
            exclude: ["README.md"]
        ),
        .testTarget(name: "ArgonautTests", dependencies: ["ArgonautConfig", "ArgonautMatch"])
    ]
)
