import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import Foundation
import Observation
import SwiftUI

/// This device's visits: a ``Visit`` on the stage's pane, given this device's key and paired Macs, its kind, and the
/// person's choices, with this device's clipboard for text; brought files have nowhere to land. The control shortcut
/// and whether ⌥Tab and ⌥Space are remapped are the person's, read afresh each time. As the scene moves between
/// phases it does as ``SceneRule`` says: a visit that leaves pauses, its link closed politely within the time the
/// system gives, and is kept as left, so a scene made again soon after opens it again. While the scene is active the
/// screen stays lit as the visit says. Coming back active while controlling after ⌘Tab or ⌘Space went to this device,
/// a line says how to send them to the Mac (``SwitchHint``), at most twice ever. How fingers point on each Mac is the
/// person's pick, kept for that Mac, and the first time ever they control a Mac by touch, a tip says the Mac trackpad's
/// gestures.
@Observable
final class StageController {
  /// Every visit in turn.
  let visit: Visit
  /// Where each visit's picture shows.
  let pane: StagePane
  // Whether the scene is active, as the screen stays lit only then.
  private var isActive = false
  @ObservationIgnored private let preferences: MobilePreferences
  @ObservationIgnored private let system: StageSystem
  @ObservationIgnored private let clock: any Clock<Duration>
  // The time on the presses' clock, since the device started, which the scene's resign is told by.
  @ObservationIgnored private let uptime: @MainActor @Sendable () -> Duration
  // Time since the controller was made, on its clock, which the scene's rule counts by.
  @ObservationIgnored private let elapsed: () -> Duration
  @ObservationIgnored private var scene = SceneRule()
  // The keys of the row that send nothing to the Mac themselves, and those of More's tray that ask it for an action.
  private static let sendsNothing: Set<KeyRowKey> = [
    .more, .paste, .mode, .keyboard, .missionControl, .appWindows, .showDesktop, .apps, .notificationCenter,
  ]
  // Waits out the scene's minute inactive; cancelled as the scene comes back or leaves.
  @ObservationIgnored private var inactive: Task<Void, Never>?
  // The scale a visit opened by a scene made again shows once its picture draws: the one it left at.
  @ObservationIgnored private var restoring: (serial: Int, scale: ViewerScale)?
  // Whether a visit was under way when the visit last moved on.
  @ObservationIgnored private var wasUnderWay = false
  // A paused visit's link closing in the background, and the time the system gave for it.
  @ObservationIgnored private var closing: (drained: Task<Void, Never>, time: Int)?

  /// Creates the controller; nothing is opened until the visit connects.
  ///
  /// - Parameters:
  ///   - device: This device's key and paired Macs.
  ///   - kind: What this device is called and how long its screen stays lit for a still picture.
  ///   - preferences: Its name, when each Mac was last opened from it, and the visit the stage left.
  ///   - seams: The system, the clipboard, the clock, the device's uptime and how each link is reached.
  ///   - rule: When a dropped link is tried again.
  ///   - onChange: Called after a visit moves on or learns which paired Mac it is at, so the paired Macs can be read
  ///     again.
  init(
    device: ThisIPad,
    kind: DeviceKind,
    preferences: MobilePreferences,
    seams: MobileSeams,
    rule: ReconnectRule = ReconnectRule(),
    onChange: @escaping () -> Void
  ) {
    let clock = seams.clock
    let clipboard = MobileClipboard(seams.pasteboard)
    // The visit is made after the pane, which reads the pick for its Mac once there is one.
    weak var opened: Visit?
    let pane = StagePane(
      clipboard: clipboard,
      choice: { preferences.keyboard },
      picked: { opened?.shown.flatMap { preferences.pointing[$0.choiceID] } },
      clock: clock
    )
    self.pane = pane
    self.preferences = preferences
    system = seams.system
    self.clock = clock
    uptime = seams.uptime
    elapsed = clock.elapsed()
    let visit = Visit(
      front: VisitFront(
        identity: device.identity,
        store: device.store,
        facts: { [preferences] in
          VisitFacts(
            name: kind.defaultName,
            here: kind.here,
            looks: preferences.looks,
            showsStats: false,
            shortcut: preferences.controlShortcut
          )
        },
        opened: { [preferences] in preferences.lastOpened[$0] = .now },
        dial: seams.dial,
        rule: rule,
        awake: .screen(quietAfter: kind.quietAfter),
        clipboard: { clipboard.reader() },
        arriving: { .refusing },
        surface: .stage(pane),
        present: {},
        download: {},
        changed: { onChange() }
      ),
      clock: clock
    )
    self.visit = visit
    opened = visit
    pane.events = StageEvents(
      resized: { [weak visit] in visit?.resize($0) },
      scale: { [weak visit] in visit?.show(scale: $0) },
      toggle: { [weak visit] in visit?.toggleControl() },
      watchingInput: { [weak visit, weak pane] in
        visit?.watchingInput()
        pane?.replayHint()
      }
    )
    follow { [weak self] in
      self?.visit.shown
    } apply: { [weak self] _ in
      self?.visitMoved()
    }
    // The screen stays lit only while the scene is active and the visit says so.
    follow { [weak self] in
      self.map { $0.isActive && $0.visit.screenAwake } ?? false
    } apply: { [system = seams.system] in
      system.keepsScreenLit($0)
    }
    // The first time ever control is had by touch, the tip about the Mac trackpad's gestures shows.
    follow { [weak pane] in
      pane.map { $0.input.controlling && $0.input.lastInput == .touch } ?? false
    } apply: { [weak pane] byTouch in
      guard byTouch, !preferences.gestureTipShown else {
        return
      }
      preferences.gestureTipShown = true
      pane?.showGestureTip()
    }
  }

  /// Opens the Mac at `address` at `scale` once its picture draws, as a scene made again soon after iOS ended Echo
  /// opens the Mac it left.
  ///
  /// - Parameters:
  ///   - address: Its address, as the list of Macs has it.
  ///   - name: The name it gives itself.
  ///   - key: The key it was paired with, if it was.
  ///   - scale: Fit, or 100%.
  func open(_ address: String, called name: String, expecting key: KeyHash?, at scale: ViewerScale) {
    visit.connect(to: address, called: name, expecting: key)
    restoring = visit.shown.map { ($0.serial, scale) }
  }

  /// Takes the visit kept as left by a scene before iOS ended Echo, if it is to be opened again now: one left within
  /// ``SceneRule/lasting``. It is kept no longer either way.
  ///
  /// - Parameter now: Now.
  /// - Returns: The visit left, to open again; nil when there is none to open.
  func takeLeft(now: Date) -> StageLeft? {
    defer { preferences.left = nil }
    guard let left = preferences.left, SceneRule.dials(leftAt: left.at, now: now) else {
      return nil
    }
    return left
  }

  /// What the stage says over the visit's picture now: the control note while it shows, and the line about how the
  /// scene last left while it plays.
  var lines: StageLines {
    pane.lines
  }

  /// Takes control or gives it back, as the menu bar's item does: once for each press of the shortcut, however often
  /// the menu's key repeats while it is held.
  func toggleControl() {
    pane.input.toggleFromMenu()
  }

  /// Switches the Mac's apps, as ⌘Tab does there.
  func switchApps() {
    pane.input.sendCommand(KeyCode.tab)
  }

  /// Opens the Mac's Spotlight, as ⌘Space does there.
  func spotlight() {
    pane.input.sendCommand(KeyCode.space)
  }

  /// Quits the app in front on the Mac, as ⌘Q does there.
  func quitApp() {
    pane.input.sendCommand(KeyCode.q)
  }

  /// What the person does on the keys row. The keys that send nothing to the Mac themselves stop here: More opens or
  /// closes its tray, Paste reads what was copied here as the finger first lifts and sends it, the first time showing
  /// the tip about pasting without being asked, once ever, the mode switches how fingers point, kept for the Mac, and
  /// the keyboard is this device's. A system action's key asks the Mac for it as the finger lands. The tip's button
  /// takes it away.
  ///
  /// - Parameter event: What happened.
  func keys(_ event: KeyRowEvent) {
    let input = pane.input
    switch event {
    case .press(.more), .activate(.more):
      input.toggleTray()
    case .press(.keyboard), .activate(.keyboard):
      input.closeTray()
    case .press(.mode), .activate(.mode):
      switchPointing()
    case .press(let key) where RowKeys.action(key) != nil, .activate(let key) where RowKeys.action(key) != nil:
      if let action = RowKeys.action(key) {
        input.systemAction(action)
      }
    case .press(.paste):
      input.armPaste()
    case .lift(.paste):
      if input.takePaste() {
        pasteFromRow()
      }
    case .activate(.paste):
      pasteFromRow()
    case .cancel(.paste):
      input.row(event, at: elapsed())
    case .openSystemSettings:
      pane.hidePasteTip()
    case .press(let key), .lift(let key), .cancel(let key), .activate(let key):
      if !Self.sendsNothing.contains(key) {
        input.row(event, at: elapsed())
      }
    case .slide:
      input.row(event, at: elapsed())
    }
  }

  // Touch, or Trackpad, the other of the two from now: kept for the visit's Mac.
  private func switchPointing() {
    let mode: TouchMode = pane.input.touchMode == .touch ? .trackpad : .touch
    pane.point(mode)
    if let shown = visit.shown {
      preferences.pointing[shown.choiceID] = mode
    }
  }

  // The row's Paste, and the tip about pasting without being asked the first time it is used, once ever.
  private func pasteFromRow() {
    pane.input.pasteFromRow()
    guard preferences.pasteTips == .zero else {
      return
    }
    preferences.pasteTips += 1
    pane.showPasteTip()
  }

  /// The window measured the picture's room.
  ///
  /// - Parameter room: Its size, in points.
  func pictureRoom(_ room: CGSize) {
    pane.room(room)
  }

  /// The window measured how far up from the foot of the picture's room what covers it reaches.
  ///
  /// - Parameter cover: How far, in points; nil while nothing covers it.
  func covered(_ cover: CGFloat?) {
    pane.covered(cover)
  }

  /// Whether the keys row shows: as it hides, every key it holds comes up.
  ///
  /// - Parameter shows: Whether it shows.
  func row(shows: Bool) {
    if !shows {
      pane.input.rowHidden()
    }
  }

  /// The scene's phase changed: the stage does as ``SceneRule`` says. Input goes to the Mac only while it is active;
  /// leaving active is when ⌘Tab or ⌘Space took the person to this device's own, which coming back may tell.
  ///
  /// - Parameter phase: The phase it is in now.
  func enter(_ phase: ScenePhase) {
    let wasActive = isActive
    isActive = phase == .active
    if wasActive, !isActive {
      pane.input.resigned(at: uptime())
    }
    pane.input.activeChanged(isActive)
    apply(scene.enter(phase, at: elapsed(), visitUnderWay: visitUnderWay))
    if !wasActive, isActive {
      tellSwitch()
    }
  }

  /// Whether the person is resizing the window by hand: the stage tells the Mac nothing meanwhile.
  ///
  /// - Parameter resizing: Whether they are.
  func resizing(_ resizing: Bool) {
    pane.resizing(resizing)
  }

  // Coming back active while controlling, with ⌥Tab and ⌥Space remapped, after ⌘Tab or ⌘Space went to this device:
  // the line that says how to send them to the Mac, counted, as it shows at most twice ever.
  private func tellSwitch() {
    let line = pane.input.switchLine(shown: preferences.switchHints)
    guard let line, preferences.remaps, visit.menu.controlling else {
      return
    }
    preferences.switchHints += 1
    pane.play(line)
  }

  private var visitUnderWay: Bool {
    visit.shown.map { !$0.ended } ?? false
  }

  private func apply(_ steps: [SceneRule.Step]) {
    for step in steps {
      switch step {
      case .stopDrawing:
        visit.showPicture(false)
      case .draw:
        visit.showPicture(true)
      case .startWait:
        waitWhileInactive()
      case .cancelWait:
        inactive?.cancel()
        inactive = nil
      case .away:
        pane.hide(true)
        pane.away(true)
      case .back:
        pane.hide(false)
        pane.away(false)
      case .pause:
        pause()
      case .resume:
        preferences.left = nil
        visit.resume()
      case .end:
        preferences.left = nil
        visit.disconnect()
      }
    }
  }

  private func waitWhileInactive() {
    // Unstructured: waits out the minute; a wait cancelled as the scene came back or left does nothing.
    inactive = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: SceneRule.inactiveLimit)) != nil, !Task.isCancelled, let self else {
        return
      }
      inactive = nil
      apply(scene.waitEnded(at: elapsed(), visitUnderWay: visitUnderWay))
    }
  }

  // The visit pauses at once and is kept as left; its link closes within the time the system gives, or at once if
  // that time runs out first.
  private func pause() {
    guard let shown = visit.shown, let drained = visit.pause() else {
      return
    }
    preferences.left = StageLeft(choiceID: shown.choiceID, scale: pane.scale, at: .now)
    endClosing()
    let time = system.beginTime { [weak self] in
      self?.closing?.drained.cancel()
      self?.endClosing()
    }
    closing = (drained, time)
    // Unstructured: the time is let go once the link has closed.
    Task { [weak self] in
      await drained.value
      self?.endClosing(time)
    }
  }

  // Lets go of the time taken: the one taken for `time`'s pause, unless a later pause took its own since, or, with none
  // named, whichever is held.
  private func endClosing(_ time: Int? = nil) {
    guard let closing, time == nil || time == closing.time else {
      return
    }
    self.closing = nil
    system.endTime(closing.time)
  }

  // A scale kept for a visit applies once its picture first draws, and a visit that ended, or that the person left, is
  // no longer kept as left.
  private func visitMoved() {
    restoreScale()
    let underWay = visitUnderWay
    if wasUnderWay, !underWay {
      preferences.left = nil
    }
    wasUnderWay = underWay
  }

  // The scale kept for the visit shown, once its picture first draws; a visit that is not the one kept for lets it go.
  private func restoreScale() {
    guard let restoring, let shown = visit.shown, shown.onStage else {
      return
    }
    self.restoring = nil
    if shown.serial == restoring.serial {
      visit.show(scale: restoring.scale)
    }
  }

}
