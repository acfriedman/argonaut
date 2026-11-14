// swift-tools-version: 6.0
import PackageDescription

/// The tools this repository checks itself with, pinned so every clone runs the same versions.
///
/// SwiftLucid lints every doc comment and module page, and SwiftStepdown puts helpers below their
/// callers. SwiftStepdown has no release yet, so it builds from its sibling checkout; pin a tag once it
/// has one. Run either from the repository's root, for example
/// `swift run --quiet -c release --package-path BuildTools swiftlucid --include-tests .`.
let package = Package(
    name: "BuildTools",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/acfriedman/SwiftLucid", exact: "0.2.0"),
        .package(path: "../../SwiftStepdown")
    ],
    targets: [.target(name: "BuildTools", path: "", exclude: ["Package.swift"])]
)
