import EchoFront
import EchoUI
import EchoViewer
import SwiftUI

extension VisitFront {
  /// What a visit on the stage works with: this device's key and paired Macs, its kind and the person's choices, read
  /// afresh each time, its clipboard, its folders for brought files, and the stage's pane.
  ///
  /// - Parameters:
  ///   - device: This device's key and paired Macs.
  ///   - kind: What this device is called, and how long its screen stays lit for a still picture.
  ///   - preferences: The person's choices, and what is kept of each Mac.
  ///   - seams: What reaches the world outside.
  ///   - saving: What the stage saves.
  ///   - pane: Where the picture shows.
  ///   - windows: The card of the Mac's windows.
  ///   - hooks: What the stage asks of its window.
  /// - Returns: The front.
  static func stage(
    device: ThisDevice,
    kind: DeviceKind,
    preferences: MobilePreferences,
    seams: MobileSeams,
    saving: VisitSaving,
    pane: StagePane,
    windows: WindowsController,
    hooks: StageHooks
  ) -> VisitFront {
    let clipboard = pane.input.clipboard
    let (arrivals, now) = (seams.arrivals, seams.now)
    return VisitFront(
      identity: device.identity,
      store: device.store,
      facts: {
        VisitFacts(
          name: kind.defaultName,
          here: kind.here,
          looks: preferences.looks,
          showsStats: false,
          shortcut: preferences.controlShortcut,
          saving: saving.shown,
          sentFiles: preferences.sentFiles,
          startsInControl: preferences.startsInControl,
          keptDisplays: preferences.shared.keptDisplays
        )
      },
      opened: { preferences.shared.opened($0, at: now()) },
      keepDisplay: { preferences.shared.keptDisplays[$0] = $1 },
      dial: seams.dial,
      rule: ReconnectRule(),
      awake: .screen(quietAfter: kind.quiet.usual),
      clipboard: { clipboard.reader() },
      arriving: { arrivals.folder($0) },
      bringAlone: MobileArrivals.alone,
      surface: .stage(pane),
      present: {},
      download: seams.openUpdates,
      changed: { hooks.visitChanged() },
      firstPicture: { picture in
        if let line = picture.line {
          Log.stage.notice("\(line, privacy: .public)")
        }
      },
      tailnetMacs: { key, macs in
        preferences.tailnets.heard(macs, from: key, at: now())
        hooks.heardTailnet()
      },
      soundOutput: seams.soundOutput,
      share: { pane.stage.share($0) },
      switching: { body in withAnimation(Motion.modeSwitch) { body() } },
      windowPicture: { [weak windows] ask, window, picture in windows?.came(picture, of: window, ask: ask) },
      windowPlaced: { pane.windowPlaced($0) }
    )
  }
}
