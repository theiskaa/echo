// swift-tools-version: 6.2
import PackageDescription

// Levels, enforced by each target's dependencies: Wire and Model (0), UI and Link (1), Host and Viewer (2), Front (3),
// the front ends (4): the Mac's app and the iPad's Mobile. Wire, Model, UI, Link, Viewer, Front and Mobile also build
// for iOS; Host and the Mac's app are the Mac's alone.
let concurrency: [SwiftSetting] = [
  .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
  .enableUpcomingFeature("InferIsolatedConformances"),
]
// Shipped code marks every unsafe expression; tests call C APIs freely and never ship.
let nonisolated = concurrency + [.defaultIsolation(nil), .strictMemorySafety()]
let mainActor = concurrency + [.defaultIsolation(MainActor.self), .strictMemorySafety()]
let tests = concurrency + [.defaultIsolation(nil)]
// On iOS 26 SwiftUI also runs views' closures, such as a ForEach's rows and a transition's fade, on its own render
// thread, where Swift 6's check that main-actor code is on the main thread stops the app. This leaves that check out
// of EchoUI as it runs; the compiler's own stay. EchoUI alone, as it only draws: elsewhere the check guards what the
// system calls.
let drawnOffMain: [SwiftSetting] = [.unsafeFlags(["-Xfrontend", "-disable-dynamic-actor-isolation"])]

let package = Package(
  name: "Echo",
  platforms: [.macOS(.v26), .iOS(.v26)],
  products: [
    .executable(name: "Echo", targets: ["EchoMac"]),
    .library(name: "EchoUI", targets: ["EchoUI"]),
    .library(name: "EchoMobile", targets: ["EchoMobile"]),
  ],
  targets: [
    .target(name: "EchoWire", swiftSettings: nonisolated),
    .target(name: "EchoModel", swiftSettings: nonisolated),
    .target(name: "EchoUI", dependencies: ["EchoModel"], swiftSettings: nonisolated + drawnOffMain),
    .target(name: "EchoLink", dependencies: ["EchoWire"], swiftSettings: nonisolated),
    .target(name: "EchoHost", dependencies: ["EchoWire", "EchoLink"], swiftSettings: nonisolated),
    .target(name: "EchoViewer", dependencies: ["EchoWire", "EchoLink"], swiftSettings: nonisolated),
    .target(
      name: "EchoFront",
      dependencies: ["EchoWire", "EchoModel", "EchoLink", "EchoViewer"],
      swiftSettings: nonisolated
    ),
    .executableTarget(
      name: "EchoMac",
      dependencies: ["EchoWire", "EchoUI", "EchoLink", "EchoHost", "EchoViewer", "EchoFront"],
      swiftSettings: mainActor
    ),
    .target(
      name: "EchoMobile",
      dependencies: ["EchoWire", "EchoUI", "EchoLink", "EchoViewer", "EchoFront"],
      swiftSettings: mainActor
    ),
    .target(name: "EchoTestClock", path: "Tests/EchoTestClock", swiftSettings: tests),
    .target(
      name: "EchoTestSupport",
      dependencies: ["EchoWire", "EchoLink", "EchoTestClock"],
      path: "Tests/EchoTestSupport",
      swiftSettings: tests
    ),
    .target(
      name: "EchoFrontTestSupport",
      dependencies: ["EchoFront"],
      path: "Tests/EchoFrontTestSupport",
      swiftSettings: tests
    ),
    .testTarget(
      name: "EchoWireTests",
      dependencies: ["EchoWire"],
      resources: [.copy("Fixtures")],
      swiftSettings: tests
    ),
    .testTarget(name: "EchoTestClockTests", dependencies: ["EchoTestClock"], swiftSettings: tests),
    .testTarget(name: "EchoModelTests", dependencies: ["EchoModel"], swiftSettings: tests),
    .testTarget(name: "EchoUITests", dependencies: ["EchoUI", "EchoModel", "EchoTestClock"], swiftSettings: tests),
    .testTarget(
      name: "EchoLinkTests",
      dependencies: ["EchoLink", "EchoWire", "EchoTestClock", "EchoTestSupport"],
      swiftSettings: tests
    ),
    .testTarget(
      name: "EchoHostTests",
      dependencies: ["EchoHost", "EchoLink", "EchoWire", "EchoTestClock", "EchoTestSupport"],
      resources: [.copy("Fixtures")],
      swiftSettings: tests
    ),
    .testTarget(
      name: "EchoViewerTests",
      dependencies: ["EchoViewer", "EchoLink", "EchoWire", "EchoTestClock", "EchoTestSupport"],
      swiftSettings: tests
    ),
    .testTarget(
      name: "EchoFrontTests",
      dependencies: [
        "EchoFront", "EchoViewer", "EchoLink", "EchoWire", "EchoModel", "EchoTestClock", "EchoTestSupport",
      ],
      swiftSettings: tests
    ),
    .testTarget(
      name: "EchoMobileTests",
      dependencies: [
        "EchoMobile", "EchoFront", "EchoViewer", "EchoLink", "EchoWire", "EchoUI", "EchoTestClock", "EchoTestSupport",
        "EchoFrontTestSupport",
      ],
      swiftSettings: tests
    ),
    .testTarget(
      name: "EchoMacTests",
      dependencies: [
        "EchoMac", "EchoFront", "EchoLink", "EchoHost", "EchoViewer", "EchoWire", "EchoUI",
        "EchoTestClock", "EchoTestSupport", "EchoFrontTestSupport",
      ],
      swiftSettings: tests
    ),
    .testTarget(
      name: "EchoSessionTests",
      dependencies: [
        "EchoHost", "EchoViewer", "EchoFront", "EchoLink", "EchoWire", "EchoTestClock", "EchoTestSupport",
      ],
      swiftSettings: tests
    ),
  ],
  swiftLanguageModes: [.v6]
)
