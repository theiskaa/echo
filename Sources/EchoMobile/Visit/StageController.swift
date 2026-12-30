import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import Foundation
import Observation
import SwiftUI
import os

/// This device's visits: a ``Visit`` on the stage's pane, given this device's key and paired Macs, its kind, and the
/// person's choices, with this device's clipboard and its folders for brought files, which Share… hands on, and for
/// what other apps drop on the picture. The control shortcut and the remaps are read afresh each time. As the scene
/// moves between phases it does as ``SceneRule`` says. Nothing watches the device's heat, power and network through a
/// pause, the background or with no visit, and the heat step held cools by that time at the next reading
/// (``HeatSteps``).
@Observable
final class StageController {
  // What Instruments calls the interval from a visit beginning to its first picture.
  private static let firstPicture: StaticString = "First picture"

  /// Every visit in turn.
  let visit: Visit
  /// Where each visit's picture shows.
  let pane: StagePane
  /// The person talking to type.
  let talk: TalkController
  /// The card of the Mac's windows.
  let windows: WindowsController
  /// The last tip said of talking; it may be over.
  var talkTip: KeyRowTip?
  /// The Mac's sound as a talk quieted it, to come back after it; nil while none did.
  @ObservationIgnored var quieted: TalkQuiet?
  /// Whether the scene is active, as the screen stays lit only then.
  private(set) var isActive = false
  // Whether the keys row shows, where the tip over it is seen.
  @ObservationIgnored private var rowShows = false
  /// What the person feels of the visit's moves: a switch they made, and how a Mac they asked for answered.
  @ObservationIgnored let haptics: Haptics
  @ObservationIgnored private var visitFeel = VisitFeel()
  // The person's choices.
  @ObservationIgnored private let preferences: MobilePreferences
  @ObservationIgnored private let system: StageSystem
  /// Has VoiceOver, where it runs, say something at once.
  @ObservationIgnored let announce: @MainActor @Sendable (String) -> Void
  /// How many times this device's sound output went away under the app.
  @ObservationIgnored let outputLosses: @Sendable () -> UInt64
  // The time on the presses' clock, since the device started, which the scene's resign is told by.
  @ObservationIgnored private let uptime: @MainActor @Sendable () -> Duration
  // The date and time now, which the visit left is kept by.
  @ObservationIgnored private let now: @MainActor @Sendable () -> Date
  // Time since the controller was made, on its clock, which the scene's rule counts by.
  @ObservationIgnored private let elapsed: () -> Duration
  @ObservationIgnored private var scene = SceneRule()
  // Waits out the scene's minute inactive; stopped as the scene comes back or leaves.
  @ObservationIgnored private let inactive: Hold
  // The scale a visit opened by a scene made again shows once its picture draws: the one it left at.
  @ObservationIgnored private var restoring: (opening: Int, scale: ViewerScale)?
  // Whether the trackpad's lesson was wanted as last looked at, so its note shows as it comes and not at each step.
  @ObservationIgnored private var lessonWasWanted = false
  // Where Echo last took control for the person, by visit and switch, so the note shows and is spoken once each time,
  // and not again as a reconnect, or leaving Echo for a moment, hides and brings back why.
  @ObservationIgnored private var taken: (opening: Int, switches: Int)?
  /// The interval Instruments shows from a visit beginning to its first picture, one for each visit begun by
  /// ``open(_:called:expecting:at:controlling:counting:)``: over as the visit's picture has the stage, as it ends or is
  /// left, or as another begins; nil while none is under way.
  @ObservationIgnored private(set) var counted: OSSignpostIntervalState?
  // The time the system gave for the links of visits left or paused to close in the background, while they close.
  @ObservationIgnored private var closing: Int?
  @ObservationIgnored private let kind: DeviceKind
  // What the stage saves, as every visit's facts read it, and what follows the device for it.
  @ObservationIgnored private let saving: VisitSaving
  // Whether the screen was last kept lit, so only a change is logged.
  @ObservationIgnored private var screenLit = false
  // What the controller follows of the visit, the pane and the person's choices, which stops as it goes.
  @ObservationIgnored private var followings: [Following] = []

  /// Creates the controller; nothing is opened until the visit connects.
  ///
  /// - Parameters:
  ///   - device: This device's key and paired Macs.
  ///   - kind: What this device is called, how long its screen stays lit for a still picture, and how it acts on its
  ///     heat.
  ///   - preferences: Its name, when each Mac was last opened from it, the visit the stage left, and Save Energy.
  ///   - seams: The system, the clipboard, the clock, the device's uptime, the date and time now, its signals, what
  ///     VoiceOver says and how each link is reached.
  ///   - uncover: Called as a press lands on the picture while something covers it, so the list of Macs over it can go.
  ///   - openPalette: Called for the palette's key while controlling.
  ///   - slid: Called as a finger slid a side of full screen in to its place, or back out.
  ///   - touched: Called as a finger touches the Mac in full screen.
  ///   - onChange: Called after a visit moves on or learns which paired Mac it is at, so the paired Macs can be read
  ///     again.
  ///   - heardTailnet: Called once a paired Mac's tailnet's Macs are kept, so a look can ask them while the visit goes
  ///     on.
  init(
    device: ThisDevice,
    kind: DeviceKind,
    preferences: MobilePreferences,
    seams: MobileSeams,
    uncover: @escaping () -> Void,
    openPalette: @escaping () -> Void,
    slid: @escaping (StageStand.Side, Bool) -> Void = { _, _ in },
    touched: @escaping () -> Void = {},
    onChange: @escaping () -> Void,
    heardTailnet: @escaping () -> Void = {}
  ) {
    let clock = seams.clock
    let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
    let clipboard = MobileClipboard(seams.pasteboard, copies: seams.copies, pause: pause)
    let playsHaptics = { [plays = seams.playsHaptics] in plays && preferences.haptics }
    let pane = StagePane(
      clipboard: clipboard,
      choice: { preferences.keyboard },
      clock: clock,
      hardwareKeyboard: seams.hardwareKeyboard(),
      hapticPlayer: seams.haptics,
      playsHaptics: playsHaptics
    )
    self.pane = pane
    talk = TalkController(
      input: pane.input,
      listening: seams.listening,
      choice: { preferences.talk },
      clock: clock
    )
    let windows = WindowsController(pane: pane)
    self.windows = windows
    outputLosses = seams.listening.outputLosses
    self.preferences = preferences
    system = seams.system
    announce = seams.announce
    inactive = Hold(on: clock)
    uptime = seams.uptime
    now = seams.now
    elapsed = clock.elapsed()
    haptics = Haptics(now: elapsed, player: seams.haptics, allowed: playsHaptics)
    self.kind = kind
    // Made before the visit, whose facts read it.
    let saving = VisitSaving(
      signals: seams.signals,
      quiet: kind.quiet,
      heatAhead: kind.heatAhead,
      saveEnergy: { preferences.saveEnergy },
      clock: clock,
      elapsed: elapsed
    )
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
            saving: saving.shown,
            sentFiles: preferences.sentFiles,
            startsInControl: preferences.startsInControl,
            keptDisplays: preferences.shared.keptDisplays
          )
        },
        opened: { [preferences, now = seams.now] in preferences.shared.opened($0, at: now()) },
        keepDisplay: { [preferences] in preferences.shared.keptDisplays[$0] = $1 },
        dial: seams.dial,
        rule: ReconnectRule(),
        awake: .screen(quietAfter: kind.quiet.usual),
        clipboard: { clipboard.reader() },
        arriving: { [arrivals = seams.arrivals] mac in arrivals.folder(mac) },
        bringAlone: MobileArrivals.alone,
        surface: .stage(pane),
        present: {},
        download: seams.openUpdates,
        changed: { onChange() },
        firstPicture: { picture in
          if let line = picture.line {
            Log.stage.notice("\(line, privacy: .public)")
          }
        },
        tailnetMacs: { [preferences, now = seams.now] key, macs in
          preferences.tailnets.heard(macs, from: key, at: now())
          heardTailnet()
        },
        soundOutput: seams.soundOutput,
        share: { [pane] items in pane.stage.share(items) },
        switching: { body in withAnimation(Motion.modeSwitch) { body() } },
        windowPicture: { [weak windows] ask, window, picture in windows?.came(picture, of: window, ask: ask) }
      ),
      clock: clock
    )
    self.visit = visit
    saving.visit = visit
    windows.visit = visit
    pane.typingZoom = TypingZoom(zoom: CGFloat(preferences.typingZoom))
    pane.events = StageEvents(
      resized: { [weak visit] in visit?.resize($0) },
      zoomed: { [weak visit] in visit?.zoomed($0) },
      toggle: { [weak visit] in visit?.toggleControl() },
      watchingInput: { [weak visit, weak pane] in
        visit?.watchingInput()
        pane?.replayHint()
      },
      watchingPaste: { [weak visit, announce] in
        // ⌘V while watching pastes nothing: the note says how it would, and Take Control bounces.
        guard let visit, let name = visit.shown?.chrome.name.inSentence else {
          return
        }
        visit.watchingInput()
        let note = MobileWords.takeToPaste(name)
        visit.say(note)
        announce(note)
      },
      uncover: uncover,
      cutOff: { [weak visit, weak pane] cut, modifiers in
        let mac = visit?.shown?.chrome.name.inSentence ?? ""
        pane?.showRowTip(KeyRowPresenter.cutOffTip(cut, modifiers: modifiers, mac: mac))
      },
      pasteMissed: { [weak self] in self?.showPasteMissed($0, rowSeen: self?.rowShows == true) },
      focusWanted: { [weak visit] in visit?.wantFocus($0) },
      frontChanged: { [weak visit] in visit?.keyChanged($0) },
      noPicture: { [weak visit] in visit?.pictureNeverDrew() },
      dragging: { [weak visit] over in
        let files = visit?.files
        return files?.drag(over: over) ?? false
      },
      dropped: { [weak visit, weak pane, copies = seams.copies] x, y, items in
        pane?.input.filesDropped()
        let files = visit?.files
        files?.drop(x: x, y: y) { ItemDrop.dropped(items, into: copies, pause: pause) }
      },
      palette: openPalette,
      slid: slid,
      touched: touched,
      keptZoom: { [weak visit] in preferences.shared.keptZoom($0, in: visit) },
      keepZoom: { [weak visit] in preferences.shared.keep($1, for: $0, in: visit) },
      keepTypingZoom: { preferences.typingZoom = Double($0) },
      lineKept: { [weak visit] in
        preferences.lineTyping && visit?.shown.map { preferences.lines.contains($0.choiceID) } == true
      },
      picked: { [weak visit] in visit?.shown.flatMap { preferences.pointing[$0.choiceID] } },
      preferred: { preferences.pointingDefault },
      trackingSpeed: { preferences.trackingSpeed },
      dragLock: { preferences.dragLock },
      padPlaces: { preferences.padPlaces },
      usedPlace: { place in
        let used = preferences.padPlaces.using(place)
        if used != preferences.padPlaces {
          preferences.padPlaces = used
        }
      }
    )
    let shown = follow { [weak self] in
      self?.visit.shown
    } apply: { [weak self] shown in
      self?.visitMoved()
      self?.feel(shown)
      self?.noteTaken(shown)
      self?.noteBack(shown)
    }
    // The screen stays lit only while the scene is active and the visit says so.
    let lit = follow { [weak self] in
      self.map { $0.isActive && $0.visit.screenAwake } ?? false
    } apply: { [weak self, system = seams.system] lit in
      system.keepsScreenLit(lit)
      self?.logScreen(lit)
    }
    // The tip about the Mac trackpad's gestures, once on this device, the first time control starts by touch, or by
    // Take Control on the card before anything was used; it counts as shown only once it has shown.
    let gestureTip = follow { [weak pane] in
      pane?.input.controlling ?? false
    } apply: { [weak self, weak pane, weak preferences] controlling in
      guard controlling, pane?.input.lastInput != .keyOrClick, preferences?.gestureTipShown == false else {
        return
      }
      // The lesson's note comes first where both are due, and the tip waits for it.
      self?.startLesson()
      pane?.showGestureTip {
        preferences?.gestureTipShown = true
      }
    }
    // The trackpad's lesson begins the first time the trackpad takes fingers on this device, or, after a key or a
    // click, as a finger next uses it, and again once the person asks for it; it is kept as done only once it ran to
    // its end or was skipped.
    let lesson = follow { [weak self] in
      self?.lessonWanted ?? false
    } apply: { [weak self] _ in
      self?.startLesson()
    }
    let lessonDone = follow { [weak pane] in
      pane?.input.lessonEnded ?? false
    } apply: { [weak preferences] ended in
      if ended {
        preferences?.trackpadLessonDone = true
      }
    }
    // Pointing, chosen in Settings or for the Mac on its page while it is open, is the way fingers point at once, so it
    // holds by the time the picture is uncovered.
    let pointing = follow { [weak preferences] in
      (preferences?.pointing, preferences?.pointingDefault)
    } apply: { [weak visit, weak pane] _ in
      if visit?.shown != nil {
        pane?.settlePointing()
      }
    }
    // Zoom to Type, turned off in Settings, ends a zoom to type that holds at once.
    let zoomsToType = follow { [weak preferences] in
      preferences?.zoomsToType ?? false
    } apply: { [weak pane] on in
      pane?.zoomsToType = on
    }
    // Line Typing, turned off in Settings, leaves Line as the switch would: at once with nothing waiting, else once
    // the line is inserted or discarded. The Mac's own choice of Line is kept for when it is on again.
    let lineTyping = follow { [weak preferences, weak pane] in
      preferences?.lineTyping == false && pane?.input.typed.leavesLine == true
    } apply: { [weak pane] leaves in
      if leaves {
        pane?.input.line = false
      }
    }
    let named = follow { [weak visit] in
      visit?.named
    } apply: { [weak windows] named in
      if let named {
        windows?.named(named)
      }
    }
    hookTalk()
    followings = [shown, lit, gestureTip, lesson, lessonDone, pointing, zoomsToType, lineTyping, named]
  }

  // Nothing is followed once the controller goes: the person's choices outlive it, and would call it on every change.
  // The screen it kept lit may sleep again, as the follow that would have let it go is stopped. Nothing watches the
  // device from here. A visit under way ends with it, as its session would keep it going with no stage to show it; one
  // paused has let go of its Mac already, and is left to drain, so its last copy still lands, and stays kept as left,
  // for a scene made again.
  isolated deinit {
    for following in followings {
      following.stop()
    }
    if screenLit {
      system.keepsScreenLit(false)
    }
    saving.end()
    if scene.leftAt == nil {
      visit.disconnect()
    }
  }

  /// Opens the Mac at `address`, at `scale` once its picture draws where one is given, as a scene made again soon
  /// after iOS ended Echo opens the Mac it left.
  ///
  /// - Parameters:
  ///   - address: Its address, as the list of Macs has it.
  ///   - name: The name it gives itself.
  ///   - key: The key it was paired with, if it was.
  ///   - scale: Fit, or 100%; nil for the scale a visit opens at, or the one already kept for the visit under way.
  ///   - controlling: Whether to control it from its first picture, where the Mac allows that.
  ///   - first: What came before the dial on the way to the visit's first picture.
  func open(
    _ address: String,
    called name: String,
    expecting key: KeyHash?,
    at scale: ViewerScale?,
    controlling: Bool = false,
    counting first: FirstPicture = FirstPicture()
  ) {
    let serial = visit.shown?.serial
    visit.connect(to: address, called: name, expecting: key, controlling: controlling, counting: first)
    if let scale {
      restoring = visit.shown.map { ($0.opening, scale) }
    }
    if visit.shown?.serial != serial {
      endCount()
      counted = Log.signposter.beginInterval(Self.firstPicture)
    }
  }

  private func endCount() {
    if let counted {
      Log.signposter.endInterval(Self.firstPicture, counted)
    }
    counted = nil
  }

  /// Takes the visit kept as left by a scene before iOS ended Echo, if it is to be opened again now: one left within
  /// ``SceneRule/watching``. It is kept no longer either way.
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

  /// Switches the Mac's apps, as ⌘Tab does there.
  func switchApps() {
    pane.input.sendCommand(KeyCode.tab)
  }

  /// Opens the Mac's Spotlight, as ⌘Space does there.
  func spotlight() {
    pane.input.sendCommand(KeyCode.space)
  }

  /// Sends one of the Mac's commands there, with its own keys alone, as its menu named for the Mac does.
  ///
  /// - Parameter command: The command.
  func run(_ command: MacCommand) {
    pane.input.run(command)
  }

  /// What the person does on the keys row. The keys that need the person's choices stop here: Paste reads what was
  /// copied here as the finger first lifts and sends it, the first time it pastes showing the tip about pasting without
  /// being asked, once ever, and when nothing of it may go, the tip saying why, whose button may paste the Mac's own
  /// copy instead; and the mode switches how fingers point, kept for the Mac. The tip's button takes it away. Where the
  /// middle rests and how the row laid out are kept for the visit, and the middle's showing that it scrolls is counted,
  /// once ever, with the tip that says so where it didn't slide. Last Window has the Mac asked for its windows as a
  /// finger lands on it. The microphone hears the person talk (``TalkController/takes(_:)``). Every other key goes to
  /// the stage's input.
  ///
  /// - Parameter event: What happened.
  func keys(_ event: KeyRowEvent) {
    guard !talk.takes(event) else {
      pane.input.feel(event)
      return
    }
    switch event {
    case .press(.paste):
      pane.input.keys.armRowPaste()
    case .lift(.paste):
      if pane.input.keys.takeRowPaste() {
        pasteFromRow()
      }
    case .activate(.paste), .press(.macCommand(.paste)), .activate(.macCommand(.paste)):
      // Paste among the shortcut keys or in the list of every key pastes what was copied here, as the row's does.
      pasteFromRow()
    case .press(let key) where pane.input.keys.pastes(key), .activate(let key) where pane.input.keys.pastes(key):
      // So does a shortcut of the person's own that is ⌘V, never the Mac's older copy in place of a newer one here.
      pasteFromRow()
    case .landed(.lastWindow), .press(.lastWindow):
      visit.askLast()
    case .cancel(.lastWindow):
      visit.leaveLast()
    case .closeTip, .openSystemSettings:
      pane.hideRowTip()
    case .pasteMacCopy:
      pane.hideRowTip()
      pane.input.pasteMacCopy()
    case .middleStart(let key):
      pane.middleRests(at: key)
      if pane.rowTip == KeyRowPresenter.scrollTip {
        pane.hideRowTip()
      }
    case .laidOut(let mode):
      pane.rowLaidOut(mode)
    case .nudged(let slid):
      showedScrolling(slid: slid)
    case .windows(let event) where event != .toggle && event != .close:
      windows.takes(event)
    case .endTalk, .fixWord:
      break
    case .press(.customize), .lift(.customize), .cancel(.customize), .activate(.customize), .press(.palette),
      .lift(.palette), .cancel(.palette), .activate(.palette), .press(.windows), .lift(.windows), .cancel(.windows),
      .activate(.windows), .lift(.lastWindow), .activate(.lastWindow), .favorite:
      // The window's own: it opens where the row's keys are arranged, the command palette, the card of the Mac's
      // windows or the last of them, or changes the favorites.
      break
    case .press, .lift, .cancel, .activate, .slide, .landed, .moved, .commandsLaidOut, .command, .showCommands,
      .closeCommands, .closeAllKeys, .touchedDimmed, .windows:
      // The panel's Paste pastes what was copied here, as the row's Paste does.
      if pane.input.row(event, at: elapsed()) {
        pasteFromRow()
      }
    }
    pane.input.feel(event)
    teachArrows(event)
  }

  /// The windows' button while the person watches: control is taken, where they see it, as the Mac names its windows
  /// and brings one forward only for who controls it, and their card opens with the keys row.
  func takeControlForWindows() {
    visit.send(.control)
    guard visit.shown?.chrome.chosen == .controlling else {
      return
    }
    pane.input.opensWindows()
  }

  /// What the person does on the typing row: Insert, Insert and Return, Discard, a tap or Discard on a line kept
  /// apart, Discard on what was typed over a paused picture, or Live or Line, kept for the visit's Mac.
  ///
  /// - Parameter event: What they did.
  func strip(_ event: TypingStripEvent) {
    switch event {
    case .send:
      pane.input.sendTyped(returning: false)
    case .sendAndReturn:
      pane.input.sendTyped(returning: true)
    case .discard:
      pane.input.clearTyped()
    case .tapped(let letter):
      pane.input.pickTyped(at: letter)
    case .editAttempt(let index):
      pane.input.editAttempt(index)
    case .discardAttempt(let index):
      pane.input.discardAttempt(index)
    case .discardAhead:
      pane.input.discardAhead()
    case .line(let line):
      if pane.input.choose(line: line), let shown = visit.shown {
        if line {
          preferences.lines.insert(shown.choiceID)
        } else {
          preferences.lines.remove(shown.choiceID)
        }
      }
    }
  }

  /// Touch, or Trackpad, the other of the two from now, from a menu: kept for the visit's Mac, unless Settings gives it
  /// that way already, so a Mac switched there and back goes on following Settings.
  func switchPointing() {
    let mode: TouchMode = pane.input.touchMode == .touch ? .trackpad : .touch
    pane.pick(mode)
    if let shown = visit.shown {
      preferences.pointing[shown.choiceID] = mode == pane.unpicked ? nil : mode
    }
  }

  // The row's Paste: when nothing went, the tip saying why; the first time it pasted, the tip about pasting without
  // being asked, once ever.
  private func pasteFromRow() {
    switch pane.input.pasteFromRow() {
    case .missed(let miss):
      showPasteMissed(miss, rowSeen: true)
      return
    case .afterKept:
      pane.input.haptics.feel(.pasteRefused)
      pane.showRowTip(KeyRowPresenter.pasteAfterKeptTip(mac: visit.shown?.chrome.name.inSentence ?? ""))
      return
    case .watching, .keyHeld:
      return
    case .pasted:
      hidePasteMissed()
    }
    guard preferences.pasteTips == .zero else {
      return
    }
    preferences.pasteTips += 1
    pane.showRowTip(KeyRowPresenter.pasteTip)
  }

  // A paste sent nothing, as what was copied here couldn't go: felt, and the tip about the keys says why, with the
  // way to paste the Mac's own copy instead. A ⌘V the row never saw, with the row away, as with a hardware keyboard or
  // Never, has the visit's note say why in its place, where it is seen, and VoiceOver read it.
  private func showPasteMissed(_ miss: PasteMiss, rowSeen: Bool) {
    pane.input.haptics.feel(.pasteRefused)
    guard rowSeen else {
      // So the row never shows it again beside this.
      hidePasteMissed()
      let why = ViewerWords.pasteMissedLine(miss, here: kind.here, mac: visit.shown?.chrome.name.inSentence ?? "")
      visit.say(why)
      // Read as it shows, once, as nothing else would draw VoiceOver to the note.
      announce(why)
      return
    }
    let mac = visit.shown?.chrome.name.inSentence ?? ""
    pane.showRowTip(KeyRowPresenter.pasteMissedTip(miss, here: kind.here, mac: mac))
  }

  // An earlier tip of a paste that sent nothing goes.
  private func hidePasteMissed() {
    if pane.rowTip?.note.title == ViewerWords.notPasted {
      pane.hideRowTip()
    }
  }

  // The arrows were tapped, which presses none: the tip says to slide on them, once ever, and never to a person who
  // has slid on them already; it waits while another tip shows.
  private func teachArrows(_ event: KeyRowEvent) {
    guard !preferences.arrowsKnown, pane.input.controlling, !pane.input.lineEdits else {
      return
    }
    switch event {
    case .slide where pane.input.beat.lit != nil:
      preferences.arrowsKnown = true
    case .lift(.arrows) where pane.rowTip == nil:
      preferences.arrowsKnown = true
      pane.showRowTip(KeyRowPresenter.arrowsTip)
    default:
      break
    }
  }

  // The middle showed that it scrolls, once ever: where it didn't slide, its tip says so, unless another tip shows,
  // when it waits for the next time.
  private func showedScrolling(slid: Bool) {
    if !slid {
      guard pane.rowTip == nil else {
        return
      }
      pane.showRowTip(KeyRowPresenter.scrollTip)
    }
    preferences.keyRowNudged = true
  }

  /// Whether the keys row shows: as it hides, every key it holds comes up.
  ///
  /// - Parameter shows: Whether it shows.
  func row(shows: Bool) {
    rowShows = shows
    if !shows {
      pane.input.rowHidden()
    }
  }

  /// The scene's phase changed: the stage does as ``SceneRule`` says. Input goes to the Mac only while it is active;
  /// leaving active is when ⌘Tab or ⌘Space took the person to this device's own, which coming back may tell. Leaving
  /// active mutes the Mac's sound, which stays muted until the person presses the speaker again.
  ///
  /// - Parameter phase: The phase it is in now.
  func enter(_ phase: ScenePhase) {
    let wasActive = isActive
    isActive = phase == .active
    if wasActive, !isActive {
      pane.input.keys.resigned(at: uptime())
      visit.muteSound()
      talk.cutShort()
    }
    pane.input.activeChanged(isActive)
    if !wasActive, isActive {
      talk.cameToFront()
    }
    let steps = scene.enter(phase, at: elapsed(), visitUnderWay: visitUnderWay)
    apply(steps)
    // A visit left just before may still wait for its last copy, its link open; a pause has taken time for it.
    if phase == .background, !steps.contains(.pause) {
      takeTime()
    }
    if !wasActive, isActive {
      tellSwitch()
    }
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

  var visitUnderWay: Bool {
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
        inactive.stop()
      case .away:
        pane.hide(true)
        pane.away(true)
      case .back:
        pane.hide(false)
        pane.away(false)
      case .pause:
        pause()
        saving.stop()
      case .resume:
        resume()
      case .resumeWatching where visit.shown?.letIn != true:
        // Asked again that long after, a Mac that never let this device in would ask a person who no longer waits.
        end()
      case .resumeWatching(let away):
        let gaveBack = visit.giveBackPaused()
        pane.lines.away = visit.shown.map { AwayReturn(serial: $0.serial, away: away, gaveBack: gaveBack) }
        resume()
      case .end:
        end()
      }
    }
  }

  private func end() {
    preferences.left = nil
    visit.disconnect()
    // The paused visit is over here and now: a Mac opened before the stage next looks at its visit is a visit newly
    // under way, whose device is followed again.
    saving.visitMoved(underWay: false, left: false)
  }

  private func resume() {
    preferences.left = nil
    visit.resume()
    if visitUnderWay {
      saving.follow()
    }
  }

  private func waitWhileInactive() {
    inactive.start(for: SceneRule.inactiveLimit) { [weak self] in
      guard let self else {
        return
      }
      apply(scene.waitEnded(at: elapsed(), visitUnderWay: visitUnderWay))
    }
  }

  // The visit pauses at once and is kept as left; its link closes in the time the system gives.
  private func pause() {
    pane.input.leaves = true
    defer { pane.input.leaves = false }
    guard let shown = visit.shown, visit.pause() != nil else {
      return
    }
    preferences.left = StageLeft(choiceID: shown.choiceID, scale: pane.ownScale, at: now())
    takeTime()
  }

  // Takes the time the system gives in the background for the visits left or paused that still end: their links close
  // within it, or at once if it runs out first.
  private func takeTime() {
    let drains = visit.drains.values
    guard !drains.isEmpty else {
      return
    }
    endClosing()
    // Time that runs out as it is given ran out before it was held: these links close all the same.
    let time = system.beginTime { [weak self] in
      for drain in drains {
        drain.cancel()
      }
      self?.endClosing()
    }
    closing = time
    // Unstructured: the time is let go once the links have closed, also where the stage went meanwhile.
    Task { [weak self, system] in
      for drain in drains {
        await drain.value
      }
      if let self {
        endClosing(time)
      } else {
        system.endTime(time)
      }
    }
  }

  // Lets go of the time taken: `time`, unless other time was taken since, or, with none named, whichever is held.
  private func endClosing(_ time: Int? = nil) {
    guard let closing, time == nil || time == closing else {
      return
    }
    self.closing = nil
    system.endTime(closing)
  }

  // A scale kept for a visit applies once its picture first draws, and a visit that ended, or that the person left,
  // is no longer kept as left.
  private func visitMoved() {
    restoreScale()
    // The interval to a first picture is over once the visit has the stage, ended or was left.
    if visit.shown.map({ $0.onStage || $0.ended }) ?? true {
      endCount()
    }
    if saving.visitMoved(underWay: visitUnderWay, left: scene.leftAt != nil) {
      preferences.left = nil
    }
    if !visitUnderWay {
      talk.end()
    }
  }

  // Echo took control for something the person asked for while they watched: the note says why, and VoiceOver
  // speaks it, each time.
  private func noteTaken(_ shown: VisitShown?) {
    guard let shown, let reason = shown.takenFor else {
      return
    }
    guard taken?.opening != shown.opening || taken?.switches != shown.switches else {
      return
    }
    taken = (shown.opening, shown.switches)
    let name = shown.chrome.name
    pane.showNote()
    announce(ViewerWords.tookControl(name, for: reason))
  }

  // The picture is back after a while away: where the person controlled the Mac before, the note says why they watch
  // it now, and VoiceOver speaks it, once.
  private func noteBack(_ shown: VisitShown?) {
    guard let away = pane.lines.away, !away.isBack, let shown, shown.serial == away.serial, shown.onStage,
      shown.chrome.hasPicture
    else {
      return
    }
    pane.lines.away?.isBack = true
    guard away.gaveBack, shown.chrome.chosen == .watching else {
      return
    }
    pane.showNote()
    announce(MobileWords.watchesAgain(away.minutes))
  }

  // Whether the trackpad's lesson belongs on a trackpad that takes fingers now: one under way, or one still to be done.
  // It is for fingers, so after a key or a click none begins until a finger uses the trackpad.
  private var lessonWanted: Bool {
    let input = pane.input
    return input.padIsLive && !preferences.trackpadLessonDone
      && (input.lessonStep != nil || input.lastInput != .keyOrClick)
  }

  // The trackpad's lesson begins, or goes on, as it comes to be wanted, under the note that says it is only practice.
  private func startLesson() {
    let wanted = lessonWanted
    defer { lessonWasWanted = wanted }
    guard wanted, !lessonWasWanted else {
      return
    }
    pane.input.startLesson()
    pane.showNote()
  }

  // The visit moved on: what of it is felt plays.
  private func feel(_ shown: VisitShown?) {
    if let moment = visitFeel.saw(shown) {
      haptics.feel(moment)
    }
  }

  // Each time the screen is kept lit or let go is logged, as a run on a device reads when Echo let the screen sleep.
  private func logScreen(_ lit: Bool) {
    guard lit != screenLit else {
      return
    }
    screenLit = lit
    Log.saving.notice("The screen \(lit ? "stays lit" : "may sleep", privacy: .public)")
  }

  // The scale kept for the visit shown, once its picture first draws; a visit that is not the one kept for lets it go.
  private func restoreScale() {
    guard let restoring, let shown = visit.shown, shown.onStage else {
      return
    }
    self.restoring = nil
    if shown.opening == restoring.opening {
      visit.show(scale: restoring.scale)
    }
  }
}
