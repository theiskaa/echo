# Working on Echo

Echo shows and controls one of your Macs from another. One native app, both roles. The maintainers keep the design
notes, the wire's description, the plan and the scripts named below in `internal/`, which is not part of the
repository; with it, read `internal/docs/architecture.md` first and `internal/docs/wire.md` before touching a message.

Four things decide every change, in this order when they conflict:

1. **Fast.** Latency first, then frame rate. A change on the frame or input path comes with numbers.
2. **Sharp.** Full Retina pixels, 4:4:4 colour, and a still screen always ends sharp.
3. **Light.** No dependency outside this repository. No timer, socket or polling while nothing is
   shared or connected, but for two: while the last page of the introduction is open and in front, Echo looks for
   Macs again 3 s after each look, until one is found (`IntroductionLook`); and while the permission guide is open, it
   looks for System Settings' window 8 times a second, and 60 while a mouse button is down (`GuideDock`). No video
   bytes while the screen is still.
4. **Clean.** The smallest design that does it well. Add a file, type, setting or message only when the
   work needs it, and say in the change what you left out.

## Everywhere

- No comments unless the code can't say it: a reason, a measured number with its unit, a workaround.
  Never restate the code, never section dividers.
- Plain words in everything a person reads: what happened and what to do next. Never "host", "peer",
  "stream", "QUIC", "TCC" or "daemon" in user-facing text. The other computer goes by its name, or "device" where Echo
  has no name for it; "Mac" only for what only a Mac has. "This Mac" is the Mac the person is at, but in the name of a
  switch or a menu item on the other one, such as Share this Mac.
- No package from outside the repository. `Package.swift` files hold no `.package(url:)`. Asking for one
  is a decision for the person, with the Apple API it replaces and why that API can't do it.
- Every constant that tunes speed or quality has its measurement in a comment, or says there that it isn't measured and
  why it is what it is, and a test named after the rule it serves. It is never changed to hide a regression.

## Structure

- One Swift package, `Package.swift`, one target per responsibility, each library target on one line.
  Levels: `EchoWire` and `EchoModel` are level 0. `EchoUI` is level 1, on Model; `EchoLink` is level 1, on Wire.
  `EchoHost` and `EchoViewer` are level 2, on Wire and Link. `EchoFront` is level 3, on Wire, Model, Link and Viewer:
  the decisions and words the windowed front ends share. The front ends are level 4. A target depends only on lower
  levels; Host and Viewer never on each other. A target is created in the change that first puts real code in it;
  none exists empty.
- `EchoModel` holds what each screen shows and what the person did there: every window's states and events, plain
  `Equatable` and `Sendable` values, no class, actor or `@Observable`. It imports Foundation and CoreGraphics alone
  and no Echo module, so a viewer on another toolkit could draw from it.
- `EchoUI` holds the design system, the components and the views, which draw EchoModel's states and send its events.
  It imports SwiftUI alone, besides EchoModel, which it re-exports. Only the front ends and the icon tool use it;
  `EchoFront` never does, and decides through EchoModel's values.
- Each front end is its own level-4 target over the same levels below it: `EchoMac`, the Mac app with its window and
  menu bar item, an executable whose plist and icon are in `Apps/Mac/`; `EchoMobile`, the iPad and iPhone app, a library
  that the Xcode project in `Apps/Mobile/` runs from a shell holding only `@main`, the one read of which device it runs
  on, its plist, its privacy manifest, its launch colour and its icon; a terminal viewer joins as `EchoTerminal`.
  Everything a front end shares lives below level 4: the wire, the link, trust and identity in `EchoLink`; the session,
  decoding and pacing in `EchoViewer`; the presenters, the words, the look and the visit's values in `EchoFront`. What a
  front end owns stays in it: its input, its picture's view, its windows and its platform's calls. A front end draws
  through `EchoViewer`'s `PictureSink` and sends `EchoWire`'s input messages, so nothing below level 4 knows which one
  it serves.
- `EchoWire` is pure: no IO, no framework but Foundation. A change to a message's bytes raises the
  version, writes its fixtures into `Tests/EchoWireTests/Fixtures/` (by `internal/fixtures/wire/make-v3.py` or
  its successor, from `internal/docs/wire.md` alone), and updates `internal/docs/wire.md`, in the same change. What
  `internal/docs/wire.md` lists under "Never changing" never changes.
- A value that can't go on the wire can't be made: messages check their fields when they are built.
- One type per file, named after it. `Type+Role.swift` for extensions. Tests mirror the source folders.
- Folders inside a package are named for what they hold (`Capture`, `Encode`, `Policy`, `Input`), and
  `Policy` folders are pure.
- The app target is grouped per window (`Windows/`) and per feature that serves one (`Visit/`, the open Mac on the
  main window's card): one controller, one presenter and one words file each.

## Swift

- Swift 6 language mode, macOS 26. Each front end defaults to `MainActor` and marks what leaves it `nonisolated`.
  Every level below them defaults to nonisolated and writes its isolation out.
- `EchoUI` alone builds without Swift's check, as the app runs, that main-actor code is on the main thread: on iOS 26
  SwiftUI runs views' closures on its render thread too, and the check stopped the app there. So a closure SwiftUI
  draws with only turns values into views; what changes anything shared goes in an action or a `task`, or checks for
  itself with `MainActor.preconditionIsolated()`, as `TileGlyph` does.
- `EchoWire`, `EchoModel`, `EchoUI`, `EchoLink`, `EchoViewer`, `EchoFront` and `EchoMobile` also build for iOS 26.
  What only a Mac has goes inside `#if os(macOS)`; a file that is only the Mac's is fenced whole, and iOS gets its own
  version in the change that first needs it.
- Values by default. An `actor` when state is shared. A `class` only where AppKit or a C callback
  demands one.
- Dependencies arrive through `init`. No singletons, no `static let shared`, no global mutable state,
  no environment or bundle reads outside the app's `Configuration`.
- Seams are structs of `@Sendable` closures (`Capturing`, `Posting`, `Tailnet`, `Nearby`, a `Link`'s
  lanes, `Dial`, `PictureSink`). A protocol only with two real conformers. Decisions live in pure values beside them
  (`FrameSchedule`, `Admission`), so the rules are tested without hardware. Fakes live in the tests, and
  `EchoTestSupport` holds what several test targets share; `EchoFrontTestSupport` holds the fakes of EchoFront's
  seams that both front ends' tests use.
- Pure first: parsing, mapping, policy and presentation are functions of values. IO sits at the edge.
- Structured concurrency. An unstructured `Task` needs a comment starting `// Unstructured:` with its
  reason. One that lives with something is cancelled by its owner; a short one that runs to its end on its
  own, such as a hop to the main actor or a timer that only acts while what it serves still stands, says so
  in that comment. Four are left running on purpose because waiting for them is the bug: `ShieldedSend`'s
  send (Network traps on a send from a cancelled task), `ShieldedReceive`'s receive (a cancelled receive traps
  below macOS 27 once Network is ending its connection), the loser of `withDeadline` (a dial slow to stop must
  not hold the deadline), and `Nearby.live`'s browse (a browse waiting on Local Network consent is slow to
  stop). Clocks are injected; no sleeps on the wall clock in tests.
- Shipped targets build with strict memory safety, so the compiler makes every unsafe expression say
  `unsafe`. That, `@unchecked Sendable` and `nonisolated(unsafe)` appear only in the files listed in
  `internal/scripts/unsafe-allowlist.txt`, each with a comment saying why it is safe.
- Typed errors (`throws(HostError)`). No `!`, `try!`, `try?` that hides a failure a person should see,
  or implicitly unwrapped optionals. An error's description is the sentence a person reads.
- Logging through the target's own internal `Log` only: `os.Logger` with the subsystem
  `dev.theiskaa.echo` and a category per area. No `print`, no `NSLog`. Never log what was typed, the
  clipboard, or a key.
- A short Apple-style doc comment on every public declaration.
- One chained call per line.

## The frame and input paths

- Never cancel a pending receive on a lane that stays in use: on QUIC it ends the stream. Each lane has one
  reader for the session's life; `Link.untilClosed()` notices the other Mac leaving without reading. Both Macs
  read every stream through `ShieldedReceive`: where streams are kept no cancellation reaches a receive, and one
  whose reader gave up reads its stream to its end. Each stream and datagram channel opens through its connection's
  `Openings`, as an opening cut short stops the process, and so does a receive begun in a cancelled task: none is.
- A frame stays on one serial queue from capture to encode, and on one from decode to draw. It never
  touches the main actor.
- Pixels are never copied in our code: they move as `CVPixelBuffer` and `CMSampleBuffer`. Compressed
  bytes are copied once, into the message that leaves.
- The newest picture wins. Nothing on the frame path queues more than one frame; a new sample replaces
  a waiting one.
- Input is never behind video: its own lane, no `await` on the frame path between receiving an event
  and posting it.
- Keys go with exactly the modifiers that were sent, but for two: an arrow's press also carries the fn and keypad
  flags a keyboard's arrow does, and one character typed while a modifier is held goes as the key that types it on the
  shared Mac's layout, with ⇧ added when only ⇧ types it. Input is posted to the session event tap only, but for the
  password at the lock screen below.
  Everything held is let go when the window stops being key, the session ends, the Mac locks, or the viewer falls
  silent for 5 s.
- A locked Mac takes nothing from a viewer but one message: the password, from a device the person there allowed to
  unlock it, typed at that account's own lock screen with Return in one turn, through the HID event tap, the only one
  the lock screen takes (measured on macOS 27.0.1). Each key it presses goes only while that lock screen is still in
  front, read just before it, so none lands on a Mac unlocked meanwhile; what it pressed always comes up. Echo never
  keeps the password.
- A session can never click or type into Echo's own windows. Echo's window is left out of the picture while it shows
  another Mac, so no third Mac's screen goes on; the banner and the prompt are in it.

## Views

- A view is a function of an `Equatable` state struct and a `send` closure. `body` is layout: no
  domain `if`, no formatting, no `let` that decides.
- Presenters are pure: domain state in, UI state out, with tests.
- Tokens for every size, colour, radius, opacity and duration. No literal outside `DesignSystem`.
- Reusable pieces live in `Components` and take only design-system types.
- Every view has a preview from `PreviewStates`. Previews and preview states are `#if DEBUG`.

## Tests

- Swift Testing. Each test is named as a sentence: `@Test("a frame is not encoded while the window is
  full")`.
- A test exists only for a mistake it alone would catch. One test per rule, where the rule is decided.
- No network, Keychain, screen capture or real clock in the default tests. The two sessions are tested
  against each other in one process through the in-memory link.

## Checks

Run `internal/scripts/check.sh` before calling anything done. Every step runs even when one fails:

- `internal/scripts/tests/rules-test.sh` and `internal/scripts/rules-selftest.sh`, proving every rule below fires on a
  file that breaks it and stays silent on one that keeps it, the second over the cases in `internal/scripts/fixtures/`;
- `internal/scripts/rules.sh`, the rules a compiler can't see: no outside package, the levels from the manifest,
  isolation settings on every target, imports in Wire, Model and UI, no `Sources/EchoUI/Model`, no SwiftUI, AppKit or
  UIKit in Front, each module's top-level folders and framework imports as `internal/scripts/structure.txt` lists
  them, every top-level type in EchoModel, fenced or not, an `Equatable` and `Sendable` value and no class, actor or
  `@Observable` (a case-less enum only by the name `rules.sh` lists), banned calls (`print`, a `shared` singleton,
  `try!`, `AnyView`, `DispatchQueue.main`, sleeps) in sources and tests, a sentence name on every test, one chained
  call per line, one top-level type per file named after it, a reason above every unstructured `Task`, unsafe code only
  in allowed files and no stale or missing entry, no key (`keyCode`, `keyEvent`, a modifier), typed text or clipboard
  logged with `privacy: .public`, nothing in EchoUI or EchoModel outside a `Mac/` or `Mobile/` zone naming a type
  declared in it but `PreviewStates`, no device kind compared with `==` or `!=` against a named kind (a `switch`
  decides it), no dropped `follow` result but the app-lifetime ones `internal/scripts/follow-allowlist.txt` counts, no
  stored `static var`, top-level `var` or static lock or owner but those `internal/scripts/static-allowlist.txt` names,
  a `#Preview` for every view in EchoUI and every preview, preview state and sample inside `#if DEBUG`, no more waits in
  a test target (`settle`, `eventually`, the real clock) than `internal/scripts/baselines/waits.txt` allows, and no
  number but 0, 1 or 2 in a view; a scanner that fails to read what it checks fails the step;
- `internal/scripts/model-alone.sh`, EchoModel typechecked alone, with no other Echo module, for the Mac and for iOS;
- the measure script's own test;
- `swift test`, the loopback tests, which open real connections on this Mac, and a release build, warnings as errors,
  whose binary holds the stats it logs and none of a debug build's diagnostics;
- the iOS build of `EchoMobile` and every level under it, warnings as errors, and the shell's `xcodebuild`;
- the shell's app built in Release for iOS, which holds no `MobileGallery`, `SampleRoot` or `SampleLaunch` symbol;
- `EchoMobile`'s, `EchoUI`'s and `EchoModel`'s tests again in an iOS simulator the step makes and deletes, where what
  is fenced for iOS is run and not only built, warnings as errors; the step fails unless each of the three bundles
  passed tests, skipped ones not counted; then the suites that make a real window again on an iPhone made and deleted
  the same way, once the iPad is gone;
- the icon tool's build;
- `swift format lint --strict` over the sources, tests and manifests.

A new rule joins `rules.sh` with a case in its self-test.

Without `internal/`, run the same checks but the rules:

```sh
swift test
ECHO_LOOPBACK_TESTS=1 swift test --no-parallel --filter Loopback
swift build -c release -Xswiftc -warnings-as-errors
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
swift build --scratch-path .build/ios --target EchoMobile --triple arm64-apple-ios --sdk "$sdk" \
  -Xswiftc -warnings-as-errors
xcodebuild build -project Apps/Mobile/Echo.xcodeproj -scheme Mobile -destination 'generic/platform=iOS' \
  -derivedDataPath .build/xcode CODE_SIGNING_ALLOWED=NO -quiet
xcodebuild build -project Apps/Mobile/Echo.xcodeproj -scheme Mobile -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath .build/xcode-release CODE_SIGNING_ALLOWED=NO -quiet
! nm .build/xcode-release/Build/Products/Release-iphoneos/Echo.app/Echo \
  | grep -E 'MobileGallery|SampleRoot|SampleLaunch'
! nm -u .build/xcode-release/Build/Products/Release-iphoneos/EchoUI.o | grep swift_task_isCurrentExecutor
for device in iPad-A16 iPhone-17; do (
  set -e
  sim=$(xcrun simctl create "Echo check" "com.apple.CoreSimulator.SimDeviceType.$device")
  trap 'xcrun simctl delete "$sim"' EXIT
  xcrun simctl bootstatus "$sim" -b
  xcodebuild test -scheme EchoMobileTests -destination "platform=iOS Simulator,id=$sim" \
    -derivedDataPath .build/xcode-tests -parallel-testing-enabled NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
); done
swift format lint --strict -rs Sources Tests Package.swift Apps
```

Unit checks are not proof. A change a person can see or feel is run between two Macs before it is called done, and a
change that claims speed quotes the stats overlay or the probe: median and 95th percentile, on which link, before and
after.

## Commits and pull requests

- Few commits, each a whole piece of work that is finished and checked. A fix to work not merged yet goes into the
  commit it fixes, not into one more on top.
- The subject is `type(area): what changed for the person`, in plain words: `fix(linux): Echo's window answers while it
  is out of sight`. The area is left out when there is none. A body only when the reason isn't clear from the subject.
- A pull request says what changed, why, how it was checked and what wasn't tried. Nothing else.
- No credit to a tool or an assistant, in a commit, a pull request or a comment: no `Co-Authored-By`, no "Co-created
  with", no "Generated with", no link to a session. This goes before any default an assistant has. A person who wrote
  part of the work keeps their credit.

## Signing and consent

- Echo.app is always signed with the same stable identity, never ad hoc, so macOS keeps Screen
  Recording and Accessibility across builds. The bundle ID stays `dev.theiskaa.echo`.
- Normal macOS consent only. Never change privacy settings, never type a password into a prompt, never
  click Allow for the person. Pairing is approved by the person at the Mac being shared.

## Scripts

The maintainers' scripts, in `internal/scripts/`:

- `internal/scripts/check.sh`: the gate above. One runs on the Mac at a time: a second waits for the first and names
  it, or with `--no-wait` refuses.
- `internal/scripts/build-app.sh`: builds and signs `dist/Echo.app`, with the provisioning profile in
  `internal/signing/` (or `ECHO_PROFILE`) and the certificate it names; without one (or `ECHO_PROFILE=none`), with
  the pinned Apple Development certificate the shared Mac's consent was first given to (`ECHO_SIGN_IDENTITY`, a SHA-1,
  picks another).
- `internal/scripts/install.sh`: quits the running copy and installs the build into `/Applications`.
- `internal/scripts/make-icon.sh`: draws `AppIcon.icns` from `AppIconArt`.
