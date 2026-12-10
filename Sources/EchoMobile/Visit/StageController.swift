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
/// gestures. While a visit is under way and not paused, it follows what the device says of its heat, power and network,
/// and gives every visit what ``SavingRule`` makes of it and of the person's Save Energy: the most new pictures a
/// second, and how long a still picture keeps the screen lit. Nothing watches the device through a pause, the
/// background or with no visit, and the heat step held cools by that time at the next reading (``HeatSteps``).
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
  // The keys of the row that send nothing to the Mac themselves; More's keys that ask it for an action send none
  // either.
  private static let sendsNothing: Set<KeyRowKey> = [.more, .paste, .mode, .keyboard]
  // Waits out the scene's minute inactive; cancelled as the scene comes back or leaves.
  @ObservationIgnored private var inactive: Task<Void, Never>?
  // The scale a visit opened by a scene made again shows once its picture draws: the one it left at.
  @ObservationIgnored private var restoring: (serial: Int, scale: ViewerScale)?
  // Whether a visit was under way when the visit last moved on.
  @ObservationIgnored private var wasUnderWay = false
  // A paused visit's link closing in the background, and the time the system gave for it.
  @ObservationIgnored private var closing: (drained: Task<Void, Never>, time: Int)?
  @ObservationIgnored private let kind: DeviceKind
  @ObservationIgnored private let signals: DeviceSignals
  // What the stage saves, as every visit's facts read it.
  @ObservationIgnored private let saving: StageSaving
  // What the device last said, the heat step held, which outlasts a pause, and what the rule last made of them.
  @ObservationIgnored private var said = SavingFacts()
  @ObservationIgnored private var heat: HeatSteps
  @ObservationIgnored private var saved: Saving
  // Whether the screen was last kept lit, so only a change is logged.
  @ObservationIgnored private var screenLit = false
  // Follows the device's signals while a visit is under way and not paused.
  @ObservationIgnored private var following: Task<Void, Never>?
  // Waits for the heat's next step down; cancelled as the device says something new or the signals stop.
  @ObservationIgnored private var cooling: Task<Void, Never>?

  /// Creates the controller; nothing is opened until the visit connects.
  ///
  /// - Parameters:
  ///   - device: This device's key and paired Macs.
  ///   - kind: What this device is called, how long its screen stays lit for a still picture, and how it acts on its
  ///     heat.
  ///   - preferences: Its name, when each Mac was last opened from it, the visit the stage left, and Save Energy.
  ///   - seams: The system, the clipboard, the clock, the device's uptime, its signals and how each link is reached.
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
    let pane = StagePane(clipboard: clipboard, choice: { preferences.keyboard }, clock: clock)
    self.pane = pane
    self.preferences = preferences
    system = seams.system
    self.clock = clock
    uptime = seams.uptime
    elapsed = clock.elapsed()
    self.kind = kind
    signals = seams.signals
    heat = HeatSteps(ahead: kind.heatAhead)
    var facts = SavingFacts()
    facts.saveEnergy = preferences.saveEnergy
    let nothing = SavingRule.saving(facts, heat: .cool, kind: kind)
    saved = nothing
    // Made before the visit, whose facts read it.
    let saving = StageSaving(nothing.shown(saveEnergy: facts.saveEnergy, usualQuiet: kind.quietAfter))
    self.saving = saving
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
            shortcut: preferences.controlShortcut,
            saving: saving.shown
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
    pane.picked = { [weak visit] in
      visit?.shown.flatMap { preferences.pointing[$0.choiceID] }
    }
    pane.preferred = { preferences.pointingDefault }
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
    } apply: { [weak self, system = seams.system] lit in
      system.keepsScreenLit(lit)
      self?.logScreen(lit)
    }
    // The first time ever control is had by touch, the tip about the Mac trackpad's gestures shows.
    // The tip about the Mac trackpad's gestures, once on this device, the first time control starts by touch; it
    // counts as shown only once it has shown.
    follow { [weak pane] in
      pane?.input.controlling ?? false
    } apply: { [weak pane] controlling in
      guard controlling, pane?.input.lastInput == .touch, !preferences.gestureTipShown else {
        return
      }
      pane?.showGestureTip {
        preferences.gestureTipShown = true
      }
    }
    // Save Energy, turned on or off in Settings or on the mark's card, acts at once.
    follow { [preferences] in
      preferences.saveEnergy
    } apply: { [weak self] _ in
      self?.save()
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
    case .press(let key), .activate(let key):
      if let action = RowKeys.action(key) {
        input.systemAction(action)
      } else if !Self.sendsNothing.contains(key) {
        input.row(event, at: elapsed())
      }
    case .lift(let key), .cancel(let key):
      if RowKeys.action(key) == nil, !Self.sendsNothing.contains(key) {
        input.row(event, at: elapsed())
      }
    case .slide:
      input.row(event, at: elapsed())
    }
  }

  // Touch, or Trackpad, the other of the two from now: kept for the visit's Mac.
  private func switchPointing() {
    let mode: TouchMode = pane.input.touchMode == .touch ? .trackpad : .touch
    pane.pick(mode)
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

  /// The window measured the picture's room and what stands at its foot.
  ///
  /// - Parameter room: The room, in points.
  func pictureRoom(_ room: PictureRoom) {
    pane.room(room)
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
        stopSignals()
      case .resume:
        preferences.left = nil
        visit.resume()
        if visitUnderWay {
          followSignals()
        }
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
      stopSignals()
    } else if underWay, !wasUnderWay {
      followSignals()
    }
    wasUnderWay = underWay
  }

  // Each time the screen is kept lit or let go is logged, as a run on a device reads when Echo let the screen sleep.
  private func logScreen(_ lit: Bool) {
    guard lit != screenLit else {
      return
    }
    screenLit = lit
    Log.saving.notice("The screen \(lit ? "stays lit" : "may sleep", privacy: .public)")
  }

  // The device's signals are followed from here, the reading as it is now coming at once.
  private func followSignals() {
    guard following == nil else {
      return
    }
    let readings = signals.follow()
    // Unstructured: follows the device while a visit is under way and not paused; cancelled as it pauses or ends,
    // which ends the stream and so stops what watches the device.
    following = Task { [weak self] in
      for await reading in readings {
        self?.read(reading)
      }
    }
  }

  // Nothing watches the device from here, and no step down is waited for; the heat step held stays until the next
  // reading, which counts the time between as cooling.
  private func stopSignals() {
    following?.cancel()
    following = nil
    cooling?.cancel()
    cooling = nil
    heat.unwatched(at: elapsed())
  }

  private func read(_ reading: SavingFacts) {
    said = reading
    heat.read(reading.heat, at: elapsed())
    save()
  }

  // What the rules make of the device and of Save Energy now: given to every visit as it changes, shown and logged.
  // Then the heat's next step down is waited for, while the device is followed.
  private func save() {
    var facts = said
    facts.saveEnergy = preferences.saveEnergy
    let next = SavingRule.saving(facts, heat: heat.held, kind: kind)
    if next != saved {
      Log.saving.notice("Saving: \(next.logLine, privacy: .public)")
      if next.cap != saved.cap {
        visit.cap(next.cap)
      }
      if next.quietAfter != saved.quietAfter {
        visit.sleepScreen(after: next.quietAfter)
      }
      saved = next
      saving.shown = next.shown(saveEnergy: facts.saveEnergy, usualQuiet: kind.quietAfter)
    }
    waitToCool()
  }

  private func waitToCool() {
    cooling?.cancel()
    cooling = nil
    guard following != nil, let due = heat.nextStepDown else {
      return
    }
    let wait = due - elapsed()
    // Unstructured: waits for the heat's next step down; cancelled as the device says something new or the signals
    // stop.
    cooling = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled, let self else {
        return
      }
      cooling = nil
      heat.settle(at: elapsed())
      save()
    }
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
