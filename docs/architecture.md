# How Echo works

When you open your Mac mini from a MacBook, the mini captures its screen and the MacBook draws
the picture. Swap the two Macs and the same app handles the other end of the connection. A Mac can
even do both at once.

On an iPhone or iPad, Echo uses the same code as the MacBook to find the mini, pair with it,
decode its picture and send input. Only the Mac app can share a screen and act on incoming input.

## What happens when you open a Mac?

You'll see two terms in the code. A **visit** lasts from the moment you open a Mac until you
leave or Echo gives up reconnecting. A **session** lasts for one connection. If Wi-Fi drops and
Echo reconnects, you're still in the same visit, now with a new session.

1. [MacSearch](../Sources/EchoFront/Finding/MacSearch.swift) looks for Macs nearby and on
   Tailscale. You see the results alongside the Macs you've paired with.
2. [ViewerSession](../Sources/EchoViewer/Session/ViewerSession.swift) connects to the Mac.
   [HostService](../Sources/EchoHost/Service/HostService.swift) checks which device is asking
   to connect and whether it needs approval. One device can watch the shared Mac at a time.
3. [HostSession](../Sources/EchoHost/Session/HostSession.swift) sends the picture and receives
   input. Each device uses the same [Link](../Sources/EchoLink/Transport/Link.swift) interface.
4. [VisitLoop](../Sources/EchoViewer/Visit/VisitLoop.swift) decides whether to try again if the
   connection drops. [ViewerPresenter](../Sources/EchoFront/Visit/ViewerPresenter.swift) decides
   what to show while you wait, such as a paused picture and **Reconnecting…**.

## Where the code lives

[Package.swift](../Package.swift) defines which targets can use each other. A target can only
depend on targets below its level. For example, `EchoHost` and `EchoViewer` both use `EchoLink`
to exchange messages. Neither imports the other.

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
[Apps/Mac](../Apps/Mac) holds its bundle metadata and icon. On iPhone and iPad,
[EchoMobileApp.swift](../Apps/Mobile/Shell/EchoMobileApp.swift) starts the app and hands
control to `EchoMobile`.

## What happens when you choose Show Stats?

When you choose **View → Show Stats**, the app sends the `toggleStats` event defined in
[ViewerEvent](../Sources/EchoModel/Viewer/ViewerEvent.swift).
[Visit](../Sources/EchoFront/Visit/Visit+Controls.swift) handles it and
[asks the presenter](../Sources/EchoFront/Visit/Visit+Drawing.swift) for an updated
[ViewerChromeState](../Sources/EchoModel/Viewer/ViewerChromeState.swift).
[ViewerOverlay](../Sources/EchoUI/Viewer/ViewerOverlay.swift) draws the result over the picture.
On an iPhone or iPad with a trackpad under the picture,
[PadStatsView](../Sources/EchoUI/Mobile/Visit/PadStatsView.swift) draws it there instead;
[PadCards](../Sources/EchoUI/Mobile/DesignSystem/PadCards.swift) decides what that trackpad has room for.

If a number is missing, you can test [which rows the presenter includes](../Sources/EchoFront/Visit/ViewerPresenter+Stats.swift)
([or the trackpad's](../Sources/EchoFront/Visit/ViewerPresenter+PadStats.swift))
without creating a SwiftUI view. If the rows don't fit, look at
[StatsView](../Sources/EchoUI/Viewer/StatsView.swift). For the frame timings themselves, start
with [ViewerMeasure](../Sources/EchoViewer/Timing/ViewerMeasure.swift).

## Follow a frame and a keystroke

```text
Shared Mac                                                Viewing device
ScreenCaptureKit → Picture → HEVC  ─── video ──────────→  Playback → Metal
             FrameSchedule         ←── acknowledgments ─  ViewerSession
               InputPoster         ←── input ───────────  keyboard or touch
```

[Picture](../Sources/EchoHost/Capture/Picture.swift) asks
[FrameSchedule](../Sources/EchoHost/Policy/FrameSchedule.swift) whether to encode the newest
frame, sharpen a still picture or wait. If another frame arrives while one is waiting, the
newer frame takes its place. The viewer acknowledges each frame as it arrives so the shared Mac
can adjust the pace.

On the viewing device, [Playback](../Sources/EchoViewer/Render/Playback.swift) decodes and draws
frames off the main actor. Each app provides a [PictureSink](../Sources/EchoViewer/Render/PictureSink.swift)
for its display.

The front end translates a key or touch into an [input message](../Sources/EchoWire/Input).
[InputPoster](../Sources/EchoHost/Input/InputPoster.swift) applies allowed events on the Mac.
Input has its own path so a large frame doesn't hold up a key release. When control ends, Echo
releases held keys and buttons.

A single [QUIC connection](../Sources/EchoLink/Transport/LinkParameters.swift) on UDP port 7678
carries separate streams for control, input and video. File transfers use their own streams.
Sound uses datagrams. If you click while copying a large file, the click can go through while
the file is still on its way.

## Pairing and updates

Finding a Mac tells Echo where to connect. To check who's on the other end, each device proves
its identity during the TLS 1.3 handshake using its own P-256 key, kept in its Keychain.
Echo does this on Tailscale too, where the connection also travels through a WireGuard tunnel.

[Admission](../Sources/EchoLink/Trust/Admission.swift) handles pairing. When you compare the codes
on two screens, each device has calculated its code from both keys and fresh random values.
The viewer commits to its value before it sees the other device's value.

If you let the MacBook open the mini, the mini still needs permission to open the MacBook.
The shared Mac keeps separate control, sound and unlock permissions for each remembered device.
It also [blocks remote clicks and keystrokes in Echo's own windows](../Sources/EchoMac/App/PostedInputGuard.swift).

Mac updates use a separate signing key. [UpdateRelease](../Sources/EchoMac/Updates/UpdateRelease.swift)
verifies the feed signature before decoding the release details. The [updater](../Sources/EchoMac/Updates)
compares the disk image with the signed record, then checks the app's version, signature, signing
team and notarization. See the [privacy policy](https://echotail.net/privacy) for what stays on
each device.

## Pick a place to start

| If you want to change… | Start here | Test it here |
| --- | --- | --- |
| When a picture sharpens | [FrameSchedule](../Sources/EchoHost/Policy/FrameSchedule.swift) | [FrameScheduleTests](../Tests/EchoHostTests/Policy/FrameScheduleTests.swift) |
| What the window says during a reconnect | [ViewerPresenter](../Sources/EchoFront/Visit/ViewerPresenter.swift) | [ViewerPresenterTests](../Tests/EchoFrontTests/Visit/ViewerPresenterTests.swift) |
| How a held key is released on disconnect | [Input handling](../Sources/EchoHost/Input) | [HeldKeyTests](../Tests/EchoSessionTests/Input/HeldKeyTests.swift) |

In `HeldKeyTests`, [Link.memoryPair](../Tests/EchoTestSupport/Memory/Link+Memory.swift) connects
both sides in one process. The test holds down a key, drops the connection and checks that the
shared Mac releases the key. Nothing gets typed into a real window.

[Run the tests](development.md) · [Contributing](../CONTRIBUTING.md) · [Report a security concern](../SECURITY.md)
