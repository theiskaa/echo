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
/// a line says how to send them to the Mac (``SwitchHint``), at most twice ever.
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
  @ObservationIgnored private let uptime: () -> Duration
  // Time since the controller was made, on its clock, which the scene's rule counts by.
  @ObservationIgnored private let elapsed: () -> Duration
  @ObservationIgnored private var scene = SceneRule()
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
  ///   - system: What it asks of the system as visits come and go.
  ///   - clock: What its waits, and its visits', are timed on; the real clock unless a test says otherwise.
  ///   - pasteboard: This device's clipboard.
  ///   - uptime: The time since the device started, the clock key presses are timed on.
  ///   - rule: When a dropped link is tried again.
  ///   - dial: How each link is reached: Echo's port at the Mac's address, unless a test says otherwise.
  ///   - onChange: Called after a visit moves on or learns which paired Mac it is at, so the paired Macs can be read
  ///     again.
  init(
    device: ThisIPad,
    kind: DeviceKind,
    preferences: MobilePreferences,
    system: StageSystem = .inert,
    clock: any Clock<Duration> = ContinuousClock(),
    pasteboard: Pasteboard,
    uptime: @escaping () -> Duration = { .seconds(ProcessInfo.processInfo.systemUptime) },
    rule: ReconnectRule = ReconnectRule(),
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly,
    onChange: @escaping () -> Void
  ) {
    let clipboard = MobileClipboard(pasteboard)
    let pane = StagePane(clipboard: clipboard, clock: clock)
    self.pane = pane
    self.preferences = preferences
    self.system = system
    self.clock = clock
    self.uptime = uptime
    elapsed = Self.elapsed(on: clock)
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
            keys: preferences.controlShortcut.shown,
            keysCapped: preferences.controlShortcut.capped
          )
        },
        opened: { [preferences] in preferences.lastOpened[$0] = .now },
        dial: dial,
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
    pane.told = { [weak visit] in visit?.resize($0) }
    pane.pick = { [weak visit] in visit?.show(scale: $0) }
    pane.input.toggle = { [weak visit] in visit?.toggleControl() }
    pane.input.watched = { [weak visit] in visit?.watchingInput() }
    pane.input.shortcut = { preferences.controlShortcut }
    pane.input.remaps = { preferences.remaps }
    follow { [weak self] in
      self?.visit.shown
    } apply: { [weak self] _ in
      self?.visitMoved()
    }
    // The screen stays lit only while the scene is active and the visit says so.
    follow { [weak self] in
      self.map { $0.isActive && $0.visit.screenAwake } ?? false
    } apply: {
      system.keepsScreenLit($0)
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
    if pane.input.keys.menuToggles() {
      visit.toggleControl()
    }
  }

  /// Switches the Mac's apps, as ⌘Tab does there.
  func switchApps() {
    pane.input.keys.sendCommand(KeyCode.tab)
  }

  /// Opens the Mac's Spotlight, as ⌘Space does there.
  func spotlight() {
    pane.input.keys.sendCommand(KeyCode.space)
  }

  /// Quits the app in front on the Mac, as ⌘Q does there.
  func quitApp() {
    pane.input.keys.sendCommand(KeyCode.q)
  }

  /// The scene's phase changed: the stage does as ``SceneRule`` says. Input goes to the Mac only while it is active;
  /// leaving active is when ⌘Tab or ⌘Space took the person to this device's own, which coming back may tell.
  ///
  /// - Parameter phase: The phase it is in now.
  func enter(_ phase: ScenePhase) {
    let wasActive = isActive
    isActive = phase == .active
    if wasActive, !isActive {
      pane.input.keys.resigned(at: uptime())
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
    let line = pane.input.keys.switchLine(shown: preferences.switchHints)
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
        pane.hide(true)
      case .draw:
        pane.hide(false)
        visit.showPicture(true)
      case .startWait:
        waitWhileInactive()
      case .cancelWait:
        inactive?.cancel()
        inactive = nil
      case .away:
        pane.away(true)
      case .back:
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

  // The time since now on `clock`.
  private static func elapsed<C: Clock<Duration>>(on clock: C) -> () -> Duration {
    let start = clock.now
    return { start.duration(to: clock.now) }
  }
}
