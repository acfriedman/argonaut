// swift-tools-version: 6.0
import PackageDescription

/// Shorthand: a keyboard launcher whose phrases live in a text file.
///
/// Layers, each depending only on the ones before it, so the compiler keeps them apart:
/// ShorthandConfig reads the phrases file into a vocabulary of verbs and targets; ShorthandMatch resolves
/// typed text against it and ranks what could come next; ShorthandLaunch performs what a phrase resolves
/// to. The `shorthand` CLI puts them in a terminal, and ShorthandApp puts them behind a hotkey.
let package = Package(
    name: "Shorthand",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "shorthand", targets: ["shorthand"]),
        .executable(name: "ShorthandApp", targets: ["ShorthandApp"]),
        .library(name: "ShorthandConfig", targets: ["ShorthandConfig"]),
        .library(name: "ShorthandMatch", targets: ["ShorthandMatch"]),
        .library(name: "ShorthandLaunch", targets: ["ShorthandLaunch"])
    ],
    targets: [
        // Each module's README is its page, which SwiftLucid reads and the build leaves out.
        .target(name: "ShorthandConfig", exclude: ["README.md"]),
        .target(name: "ShorthandMatch", dependencies: ["ShorthandConfig"], exclude: ["README.md"]),
        .target(name: "ShorthandLaunch", dependencies: ["ShorthandMatch"], exclude: ["README.md"]),
        .executableTarget(
            name: "shorthand",
            dependencies: ["ShorthandConfig", "ShorthandMatch", "ShorthandLaunch"],
            exclude: ["README.md"]
        ),
        .executableTarget(
            name: "ShorthandApp",
            dependencies: ["ShorthandConfig", "ShorthandMatch", "ShorthandLaunch"],
            exclude: ["README.md"]
        ),
        .testTarget(name: "ShorthandTests", dependencies: ["ShorthandConfig", "ShorthandMatch"])
    ]
)
