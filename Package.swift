// swift-tools-version: 6.2

import PackageDescription

// Window hosting uses AppKit on macOS and UIKit elsewhere, including Mac Catalyst.
// watchOS has neither, so only offscreen rendering is available there.
// HOSTING marks code that needs a window on either framework; the other two pick the framework.
let hostingSettings: [SwiftSetting] = [
    .define("HOSTING", .when(platforms: [.macOS, .iOS, .tvOS, .visionOS, .macCatalyst])),
    .define("HOSTING_APPKIT", .when(platforms: [.macOS])),
    .define("HOSTING_UIKIT", .when(platforms: [.iOS, .tvOS, .visionOS, .macCatalyst])),
]

// XCUIAutomation ships with Xcode for every Apple platform. Linux, where `swift test` also builds
// this target, has no UI automation, so the whole product compiles to nothing there.
// Touch gestures are missing on tvOS, which navigates with the remote, and only iOS-family
// platforms other than tvOS and watchOS have a software keyboard the helpers can inspect.
let automationSettings: [SwiftSetting] = [
    .define("XCUI_AUTOMATION", .when(platforms: [.macOS, .iOS, .tvOS, .visionOS, .watchOS, .macCatalyst])),
    .define("XCUI_GESTURES", .when(platforms: [.macOS, .iOS, .visionOS, .watchOS, .macCatalyst])),
    .define("XCUI_SOFTWARE_KEYBOARD", .when(platforms: [.iOS, .visionOS, .macCatalyst])),
]

let package = Package(
    name: "SwiftTestCommons",
    platforms: [.macOS(.v15), .iOS(.v18), .tvOS(.v18), .visionOS(.v2), .watchOS(.v11)],
    products: [
        // Helpers with no testing-framework imports. Safe to link into a shipping
        // binary, such as a device-automation tool.
        .library(name: "SwiftTestCommons", targets: ["SwiftTestCommons"]),
        // XCUITest helpers. Link into UI test targets only.
        .library(name: "SwiftTestCommonsXCUI", targets: ["SwiftTestCommonsXCUI"]),
        // SwiftUI hosting and rendering helpers. Link into hosted-view test targets.
        .library(name: "SwiftTestCommonsUI", targets: ["SwiftTestCommonsUI"]),
    ],
    targets: [
        .target(name: "SwiftTestCommons"),
        .target(name: "SwiftTestCommonsUI", swiftSettings: hostingSettings),
        .testTarget(
            name: "SwiftTestCommonsUITests", dependencies: ["SwiftTestCommonsUI"], swiftSettings: hostingSettings),
        .target(name: "SwiftTestCommonsXCUI", dependencies: ["SwiftTestCommons"], swiftSettings: automationSettings),
        .testTarget(name: "SwiftTestCommonsTests", dependencies: ["SwiftTestCommons"]),
        .testTarget(
            name: "SwiftTestCommonsXCUITests", dependencies: ["SwiftTestCommons", "SwiftTestCommonsXCUI"],
            swiftSettings: automationSettings),
    ],
    swiftLanguageModes: [.v6]
)
