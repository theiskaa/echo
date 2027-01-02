# Developing Echo

You can build Echo and run the Mac tests on one Apple silicon Mac running macOS 26 or later.
Install the full version of Xcode 27.2 or later: Echo uses types that Xcode 26 doesn't have, and we
haven't tried anything between the two. If you plan to work on the iPhone or iPad app, install iOS
platform support and an iOS simulator runtime in Xcode too.

We use Xcode 27.2 in [CI](../.github/workflows/check.yml). [Package.swift](../Package.swift)
specifies Swift tools 6.2 and Swift 6 language mode.

## Run your first test suite

Clone Echo, or use your fork's URL if you plan to open a pull request. Run the rest of the
commands from the `echo` directory.

```sh
git clone https://github.com/theiskaa/echo.git
cd echo
xcodebuild -version
swift --version
swift test --filter FrameScheduleTests
```

The first run takes a little longer because Swift builds the package and its tests. Look for
`FrameScheduleTests` in the results. You can run this suite without recording your screen,
pairing another Mac or signing the app.

Try reading [the test called `window()`](../Tests/EchoHostTests/Policy/FrameScheduleTests.swift)
alongside [FrameSchedule](../Sources/EchoHost/Policy/FrameSchedule.swift). The shared Mac has
sent a frame and is waiting for the viewer to acknowledge it. A new frame is ready. Should Echo
encode it yet? The test asks that question twice, just before and just after the acknowledgment.

## Building for an Intel Mac

On an Apple silicon Mac with Xcode 27.3, build the Intel executable for macOS 26 from the
repository root.

```sh
swift build --triple x86_64-apple-macosx26.0 --product Echo -c release -Xswiftc -warnings-as-errors
```

This produces an executable for testing. The [Mac download](https://echotail.net) is still for
Apple silicon. The Intel build was tested on a Mac Pro with a Xeon W and a Radeon Pro W5700X.
Opening another Mac requires Metal. Decoding 4:4:4 video in software can increase CPU use.

Sharing requires a hardware HEVC Main encoder. Echo fits the picture within 3840 × 2160 pixels
in landscape or 2160 × 3840 in portrait, without changing the display resolution. It uses 4:2:0
colour and skips the sharpening passes after motion stops. Small coloured text can look softer.
Zoom in to see more detail in part of the display.

## Local checks

```sh
swift format lint --strict -rs Sources Tests Package.swift Apps
swift test
swift build -c release -Xswiftc -warnings-as-errors
```

These commands check formatting, run the Mac tests and build the release executable. Everything
you need for these checks is in the public repository. You can ignore references to the
maintainers' `internal/` directory.

The tests that open real connections between two ends on your Mac are left out of `swift test`. Run
them after a change to how Macs connect or how Echo updates:

```sh
ECHO_LOOPBACK_TESTS=1 swift test --no-parallel --filter Loopback
```

Maintainers package the executable into `Echo.app`, sign it and submit it to Apple for notarization.
If you just want to use Echo, [download the signed app](https://echotail.net).

### If a check fails

If `xcodebuild` says you're using Command Line Tools, run `xcode-select -p` to see which
installation is active. To use Xcode in this shell, run
`export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`. Adjust the path if you keep
Xcode somewhere else.

## Mobile builds and tests

First build the [EchoMobile library](../Sources/EchoMobile), then build the
[app that runs it](../Apps/Mobile). You can do both without a signing identity.

```sh
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
swift build --scratch-path .build/ios --target EchoMobile --triple arm64-apple-ios --sdk "$sdk" \
  -Xswiftc -warnings-as-errors
xcodebuild build -project Apps/Mobile/Echo.xcodeproj -scheme Mobile \
  -destination 'generic/platform=iOS' -derivedDataPath .build/xcode CODE_SIGNING_ALLOWED=NO -quiet
```

The shared [EchoMobileTests scheme](../.swiftpm/xcode/xcshareddata/xcschemes/EchoMobileTests.xcscheme)
runs `EchoMobileTests`, `EchoUITests` and `EchoModelTests` on iOS. Run it from the package root.
The commands below create a temporary iPad simulator and remove it when the tests finish.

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

Check that all three suites ran. To run them on an iPhone as well, as the checks do, use `iPhone-17`
in place of `iPad-A16`. The [CI workflow](../.github/workflows/check.yml) also checks the
Release build of the mobile app for debug-only samples.

## Code and test conventions

- Keep each type in a file named after it. Use `Type+Role.swift` for extensions. Mirror the source
  folders in [Tests](../Tests).
- Keep decisions in pure functions so you can test them without hardware. Pass in the clock and
  the code that captures the screen, sends input or talks to the network.
- Use structured concurrency. If you need an unstructured task, explain why and when it ends
  in a `// Unstructured:` comment.
- Use Swift Testing. Name each test with a sentence describing the rule. Avoid real time, network
  access, the Keychain and screen capture in default tests. See
  [EchoTestClock](../Tests/EchoTestClock) and [EchoTestSupport](../Tests/EchoTestSupport).
- Keep views focused on rendering state and sending events. Test the presenter's decisions, use
  [design tokens](../Sources/EchoUI/DesignSystem) and keep previews inside `#if DEBUG`.
- Keep typed text, clipboard contents, passwords and keys out of logs. Never automate consent.
- Talk to the maintainers before changing a message format. We'll need to
  [bump the version](../Sources/EchoWire/Codec/WireVersion.swift), update the
  [fixtures](../Tests/EchoWireTests/Fixtures) and specification, and test compatibility.
  Maintainers handle the private specification and fixture tools.

See [AGENTS.md](../AGENTS.md) for the full engineering rules and the
[architecture guide](architecture.md) for module boundaries.

## Measuring performance

On the Mac showing the picture, choose **View → Show Stats**. Try the same action before and
after your change. Use the same Macs, screen resolution and network for both runs. For example,
scroll through the same document for the same length of time. When you stop, check that the text
gets sharp again.

Record both **Delay** numbers in milliseconds. The first is the median and the second is the
95th percentile. Include **Frames**, **Round trip**, how long you ran the test and whether you
used the local network or Tailscale.

If you changed how input works, try holding a key while you give back control. Check that the
other Mac releases it. Mention anything you couldn't test in your pull request.

[Contributing](../CONTRIBUTING.md) · [Get help](../SUPPORT.md)
