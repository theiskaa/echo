# Developing Echo

Use an Apple silicon Mac with macOS 26 or later and the full Xcode installation. The
[check workflow](../.github/workflows/check.yml) uses Xcode 27.2. The [package](../Package.swift)
declares Swift tools 6.2 and Swift 6 language mode. To test mobile code, install iOS platform support
and an iOS simulator runtime in Xcode.

## Run one test suite

Use your fork's URL if you're preparing a pull request. Run the remaining commands from the
repository root.

```sh
git clone https://github.com/theiskaa/echo.git
cd echo
xcodebuild -version
swift --version
swift test --filter FrameScheduleTests
```

The first run compiles the package and its tests. Look for `FrameScheduleTests` in the result.
Open [the tests](../Tests/EchoHostTests/Policy/FrameScheduleTests.swift) beside
[FrameSchedule](../Sources/EchoHost/Policy/FrameSchedule.swift). In `window()`, the test fills the
send window, supplies another picture and acknowledges the first one. Watch how the next decision
changes from waiting to encoding. No display capture, second Mac or signing certificate is needed.

## Local checks

```sh
swift format lint --strict -rs Sources Tests Package.swift Apps
swift test
swift build -c release -Xswiftc -warnings-as-errors
```

These check formatting, run the test suites on macOS and compile the release executable. Maintainers
package that executable into `Echo.app`, sign the bundle and arrange notarization separately.
Use the [distributed Mac app](https://echotail.net) for ordinary use. The public checks work
without the maintainers' `internal/` directory.

If `xcodebuild` reports that only Command Line Tools are selected, check `xcode-select -p`.
To select a full installation for the current shell, set
`export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` and adjust the path if needed.

If `FixtureBytesTests` reports truncated paths like `ixtures/v5/…` in a temporary checkout under
`/private/tmp`, retry from a fresh checkout in your home directory. Leave the fixtures intact.

## Mobile builds and tests

The package contains [EchoMobile](../Sources/EchoMobile). The Xcode project in
[Apps/Mobile](../Apps/Mobile) wraps it in an app. Build both without signing for a device.

```sh
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
swift build --scratch-path .build/ios --target EchoMobile --triple arm64-apple-ios --sdk "$sdk" \
  -Xswiftc -warnings-as-errors
xcodebuild build -project Apps/Mobile/Echo.xcodeproj -scheme Mobile \
  -destination 'generic/platform=iOS' -derivedDataPath .build/xcode CODE_SIGNING_ALLOWED=NO -quiet
```

The shared [EchoMobileTests scheme](../.swiftpm/xcode/xcshareddata/xcschemes/EchoMobileTests.xcscheme)
runs `EchoMobileTests`, `EchoUITests` and `EchoModelTests` on iOS. Run it from the package root.
This block creates a temporary iPad simulator and removes that simulator when the block exits.

```sh
(
  set -e
  sim=$(xcrun simctl create "Echo tests" com.apple.CoreSimulator.SimDeviceType.iPad-A16)
  trap 'xcrun simctl delete "$sim"' EXIT
  xcrun simctl bootstatus "$sim" -b
  xcodebuild test -scheme EchoMobileTests -destination "platform=iOS Simulator,id=$sim" \
    -derivedDataPath .build/xcode-tests -parallel-testing-enabled NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
)
```

Check that all three suites ran. The [CI workflow](../.github/workflows/check.yml) also checks the
Release build of the mobile app for debug-only samples.

## Code and test conventions

- Keep each type in a file named after it. Use `Type+Role.swift` for extensions. Mirror the source
  folders in [Tests](../Tests).
- Keep decisions in pure functions of values. Pass clocks, capture, input and network operations
  into the code that needs them. Use structured concurrency and state the lifetime of an
  unstructured task in a `// Unstructured:` comment.
- Use Swift Testing. Name each test with a sentence describing the rule. Avoid real time, network
  access, the Keychain and screen capture in default tests. See
  [EchoTestClock](../Tests/EchoTestClock) and [EchoTestSupport](../Tests/EchoTestSupport).
- Keep views focused on rendering state and sending events. Test the presenter's decisions, use
  [design tokens](../Sources/EchoUI/DesignSystem) and keep previews inside `#if DEBUG`.
- Keep typed text, clipboard contents, passwords and keys out of logs. Never automate consent.
- Coordinate changes to the bytes exchanged between devices with maintainers. A format change needs
  a [version bump](../Sources/EchoWire/Codec/WireVersion.swift), matching
  [fixtures](../Tests/EchoWireTests/Fixtures), compatibility tests and a specification update.
  Maintainers handle the private specification and fixture tooling.

See [AGENTS.md](../AGENTS.md) for the full engineering rules and the
[architecture guide](architecture.md) for module boundaries.

## Measuring performance

On the viewing Mac, open **View → Show Stats** while connected. Repeat the same action on the
base revision and your change, using the same Macs, resolution, network and workload. Record both
**Delay** values in milliseconds, the median and 95th percentile. Include **Frames**, **Round trip**
and the duration of the run. Distinguish a local connection from one over Tailscale.

For example, scroll the same document for the same interval, stop and check that the final text
becomes sharp. For an input change, also check that a held key releases when you give back control.
Report what you measured and anything you couldn't test.

[Contributing](../CONTRIBUTING.md) · [Get help](../SUPPORT.md)
