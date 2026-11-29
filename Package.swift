// swift-tools-version: 6.2

import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "Equatable",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .watchOS(.v9)
    ],
    products: [
        .library(
            name: "Equatable",
            targets: [
                "Equatable"
            ]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "600.0.0"..<"700.0.0")
    ],
    targets: [
        .macro(
            name: "EquatableMacros",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax")
            ],
            path: "Sources/Macros",
            swiftSettings: .default
        ),
        .target(
            name: "Equatable",
            dependencies: [
                .target(name: "EquatableMacros")
            ],
            path: "Sources/Equatable",
            swiftSettings: .default
        ),
        .executableTarget(
            name: "EquatablePlayground",
            dependencies: [
                "Equatable"
            ],
            path: "Sources/Playground",
            swiftSettings: .default
        ),
        .testTarget(
            name: "EquatableTests",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacrosGenericTestSupport", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax"),
                .target(name: "Equatable"),
                .target(name: "EquatableMacros")
            ],
            path: "Sources/Tests",
            // An expansion that makes strict memory safety warn, as reading `nonisolated(unsafe)` without `unsafe` does, fails the build.
            swiftSettings: .default + [.treatWarning("StrictMemorySafety", as: .error)]
        ),
        // Default MainActor isolation (SE-0466), which new Xcode app targets turn on: the expansion has to compile there too.
        .testTarget(
            name: "EquatableIsolationTests",
            dependencies: [
                .target(name: "Equatable")
            ],
            path: "Sources/IsolationTests",
            swiftSettings: .default + [.defaultIsolation(MainActor.self)]
        )
    ]
)

// MARK: - SwiftSetting
private extension SwiftSetting {
    static let disableReflectionMetadata = SwiftSetting.unsafeFlags(["-Xfrontend", "-disable-reflection-metadata"], .when(configuration: .release))
    static let internalizeAtLink = SwiftSetting.unsafeFlags(["-Xfrontend", "-internalize-at-link"], .when(configuration: .release))
    static let approachableConcurrency = SwiftSetting.enableUpcomingFeature("ApproachableConcurrency")
    static let existentialAny = SwiftSetting.enableUpcomingFeature("ExistentialAny")
    static let internalImportsByDefault = SwiftSetting.enableUpcomingFeature("InternalImportsByDefault")
    static let memberImportVisibility = SwiftSetting.enableUpcomingFeature("MemberImportVisibility")
}

// MARK: - SwiftSetting
private extension Array<SwiftSetting> {
    static let `default`: Self = [
        .disableReflectionMetadata,
        .internalizeAtLink,
        .approachableConcurrency,
        .existentialAny,
        .internalImportsByDefault,
        .memberImportVisibility,
        .strictMemorySafety()
    ]
}
