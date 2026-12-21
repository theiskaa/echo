# How Echo works

A Mac can share its screen and open another Mac at the same time. The iPhone and iPad apps can
open a Mac. All three use the same code to find a Mac, pair with it, decode its picture and send
input. The code that captures a screen and applies that input runs only on macOS.

## Follow a visit

A **visit** starts when you open a Mac and lasts until you leave or Echo gives up reconnecting.
A **session** lasts for one connection. If Wi-Fi drops and Echo reconnects, the visit can span
several sessions.

1. [MacSearch](../Sources/EchoFront/Finding/MacSearch.swift) brings together Macs found nearby
   and on Tailscale. The app shows them alongside the Macs it remembers.
2. [ViewerSession](../Sources/EchoViewer/Session/ViewerSession.swift) connects to the Mac.
   [HostService](../Sources/EchoHost/Service/HostService.swift) checks who is asking and handles
   approval. The shared Mac serves one active viewer at a time.
3. [HostSession](../Sources/EchoHost/Session/HostSession.swift) sends the picture and receives
   input. Each device uses the same [Link](../Sources/EchoLink/Transport/Link.swift) interface.
4. [VisitLoop](../Sources/EchoViewer/Visit/VisitLoop.swift) decides when to start another session
   after a drop. [ViewerPresenter](../Sources/EchoFront/Visit/ViewerPresenter.swift) turns that
   state into what a person sees, such as a paused picture and **Reconnecting**.

## Where the code lives

[Package.swift](../Package.swift) defines the dependency graph. Each target can depend only on
lower levels. The two level 2 targets communicate through messages and never import each other.

| Level | Target | Responsibility |
| --- | --- | --- |
| 0 | [EchoWire](../Sources/EchoWire) | Message types, field validation, encoding and decoding. No I/O. |
| 0 | [EchoModel](../Sources/EchoModel) | Values that describe what a view shows and which events it can send |
| 1 | [EchoLink](../Sources/EchoLink) | Discovery, identity, pairing, transport, clipboard and file handling |
| 1 | [EchoUI](../Sources/EchoUI) | SwiftUI views, design tokens, components and previews |
| 2 | [EchoHost](../Sources/EchoHost) | Screen capture, encoding, display selection, sound and input on the shared Mac |
| 2 | [EchoViewer](../Sources/EchoViewer) | Connections, reconnects, decoding, playback and timing |
| 3 | [EchoFront](../Sources/EchoFront) | Shared presentation logic, actions, settings and visit state |
| 4 | [EchoMac](../Sources/EchoMac) | Mac app, menu bar, permissions, platform input and updates |
| 4 | [EchoMobile](../Sources/EchoMobile) | Touch, keyboard, camera pairing and the iPhone and iPad interface |

The Mac executable starts in [Main.swift](../Sources/EchoMac/App/Main.swift).
[Apps/Mac](../Apps/Mac) holds its bundle metadata and icon. The small
[mobile app](../Apps/Mobile/Shell/EchoMobileApp.swift) launches the `EchoMobile` library.

## From a menu action to the screen

For **View → Show Stats**, the app sends the `toggleStats` event defined in
[ViewerEvent](../Sources/EchoModel/Viewer/ViewerEvent.swift).
[Visit](../Sources/EchoFront/Visit/Visit+Controls.swift) handles it and
[asks the presenter](../Sources/EchoFront/Visit/Visit+Drawing.swift) for an updated
[ViewerChromeState](../Sources/EchoModel/Viewer/ViewerChromeState.swift).
[ViewerOverlay](../Sources/EchoUI/Viewer/ViewerOverlay.swift) draws the result.

That split lets you test [how the numbers are chosen](../Sources/EchoFront/Visit/ViewerPresenter+Stats.swift)
without creating a SwiftUI view. Change [StatsView](../Sources/EchoUI/Viewer/StatsView.swift) for
layout, or [ViewerMeasure](../Sources/EchoViewer/Timing/ViewerMeasure.swift) for frame timing.

## Follow a frame and a keystroke

```text
Shared Mac                                                Viewing device
ScreenCaptureKit → Picture → HEVC  ─── video ──────────→  Playback → Metal
             FrameSchedule         ←── acknowledgments ─  ViewerSession
               InputPoster         ←── input ───────────  keyboard or touch
```

[Picture](../Sources/EchoHost/Capture/Picture.swift) asks
[FrameSchedule](../Sources/EchoHost/Policy/FrameSchedule.swift) whether to encode the newest
picture, sharpen a still one or wait. A newer capture replaces a waiting one. The viewer acknowledges
frames as they arrive so the shared Mac can adjust the pace. [Playback](../Sources/EchoViewer/Render/Playback.swift)
decodes and draws away from the main actor. The app supplies a
[PictureSink](../Sources/EchoViewer/Render/PictureSink.swift) for its display.

The front end translates a key or touch into an [input message](../Sources/EchoWire/Input).
[InputPoster](../Sources/EchoHost/Input/InputPoster.swift) applies allowed events on the Mac.
Input has its own path so a large frame doesn't hold up a key release. When control ends, Echo
releases held keys and buttons.

A single [QUIC connection](../Sources/EchoLink/Transport/LinkParameters.swift) on UDP port 7678
carries separate streams for control, input and video. File transfers use their own streams.
Sound uses datagrams. This lets a file transfer proceed without putting its bytes ahead of a click
in the same queue.

## Pairing and updates

Discovery finds an address. Echo still checks the identity at that address, including on Tailscale.
The connection uses TLS 1.3, and each device has its own P-256 identity in the Keychain.
On Tailscale, the encrypted connection also travels inside the network's WireGuard tunnel.
[Admission](../Sources/EchoLink/Trust/Admission.swift) handles pairing and recognition. When
comparing codes, both devices derive a code from their keys and fresh random values. The viewer
commits to its value before seeing the other one. Remembering a device authorizes it in the
direction approved on the shared Mac. Sound and unlock permissions belong to that device.
The shared Mac [blocks remote input to Echo's own windows](../Sources/EchoMac/App/PostedInputGuard.swift).

Mac updates use a separate signing key. [UpdateRelease](../Sources/EchoMac/Updates/UpdateRelease.swift)
verifies the feed signature before decoding the release details. The [updater](../Sources/EchoMac/Updates)
checks the disk image against the signed record and checks the app's version, signature, signing team
and notarization. The [privacy policy](https://echotail.net/privacy) describes what stays on each device.

## Pick a place to start

| If you want to change… | Start here | Test it here |
| --- | --- | --- |
| When a picture sharpens | [FrameSchedule](../Sources/EchoHost/Policy/FrameSchedule.swift) | [FrameScheduleTests](../Tests/EchoHostTests/Policy/FrameScheduleTests.swift) |
| What the window says during a reconnect | [ViewerPresenter](../Sources/EchoFront/Visit/ViewerPresenter.swift) | [ViewerPresenterTests](../Tests/EchoFrontTests/Visit/ViewerPresenterTests.swift) |
| How a held key is released on disconnect | [Input handling](../Sources/EchoHost/Input) | [HeldKeyTests](../Tests/EchoSessionTests/Input/HeldKeyTests.swift) |

For the last example, [Link.memoryPair](../Tests/EchoTestSupport/Memory/Link+Memory.swift)
connects both sessions in one process. The test can drop the connection and check what happened
to the held key without typing into a real window.

[Run the tests](development.md) · [Contributing](../CONTRIBUTING.md) · [Report a security concern](../SECURITY.md)
