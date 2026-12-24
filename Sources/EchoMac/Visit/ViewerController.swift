import EchoFront
import EchoLink
import EchoViewer
import Foundation

/// The main window's visits: a ``Visit`` on the window's card, given this Mac's name, certificate and paired Macs, the
/// person's choices, the clipboard and the picture's pane. The app reads and drives the visit itself; what stays here
/// is what only the Mac has: what this Mac saves while a visit is under way, and in a debug build, the hold on the
/// links.
final class ViewerController {
  /// Every visit in turn, on the window's card.
  let visit: Visit
  /// What this Mac saves while it shows another, as its heat, Low Power Mode and network ask, and Save Energy lets it:
  /// followed while a visit is under way, and told at once as Save Energy changes.
  let saving: VisitSaving
  // Whether a visit was under way when the visit last moved on.
  private var wasUnderWay = false
  // What the controller follows of the visit and the person's choices, which stops as it goes.
  private var followings: [Following] = []
  #if DEBUG
    // The stall the Debug menu makes on the links dialled so far, and the end of the hold under way.
    private let fault: LinkFault
    private let holding = Hold()
  #endif

  /// Creates the controller for the main window's card.
  ///
  /// - Parameters:
  ///   - thisMac: This Mac's name, certificate and paired Macs.
  ///   - preferences: The names and icons chosen, the control shortcut, whether the stats show, and when each Mac was
  ///     last opened.
  ///   - pane: The picture and what sits on it, which every visit uses in turn.
  ///   - arriving: A folder for one visit's brought files, where they arrive and are kept.
  ///   - dial: How each link is reached: Echo's port at the Mac's address, or a debug build's relay, unless a test says
  ///     otherwise.
  ///   - now: The time now, for when a Mac was last opened; the real clock unless given.
  ///   - signals: This Mac's heat, Low Power Mode and network; its own unless a test says otherwise.
  ///   - clock: What the visit's waits and the heat's steps are timed on; the real clock unless given.
  ///   - asks: What a visit asks of the app around it.
  init(
    thisMac: ThisMac,
    preferences: Preferences,
    pane: PicturePane,
    arriving: @escaping () -> ArrivalFolder = { .refusing },
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly,
    now: @escaping () -> Date = { .now },
    signals: DeviceSignals = .mac,
    clock: any Clock<Duration> = ContinuousClock(),
    asks: ViewerAsks
  ) {
    #if DEBUG
      let fault = LinkFault()
      self.fault = fault
      // Each link open to the Debug menu's hold.
      let dialling: ViewerSession.Dial = { [fault] address, name, identity, key, limit async throws(LinkError) in
        try await dial(address, name, identity, key, limit)
          .held(by: fault)
      }
    #else
      let dialling = dial
    #endif
    // Made before the visit, whose facts read it. A Mac keeps its display awake itself while the picture shows, so it
    // gives no quiet times, and it stands on a desk or a lap, so it acts on its heat as the system reads it.
    let saving = VisitSaving(
      signals: signals,
      quiet: nil,
      heatAhead: 0,
      saveEnergy: { preferences.saveEnergy },
      clock: clock,
      elapsed: clock.elapsed()
    )
    self.saving = saving
    let visit = Visit(
      front: VisitFront(
        identity: thisMac.identity,
        store: thisMac.store,
        facts: { [name = thisMac.name, preferences] in
          VisitFacts(
            name: name,
            here: .mac,
            looks: preferences.looks,
            showsStats: preferences.showStats,
            shortcut: preferences.controlShortcut,
            saving: Self.shown(saving.shown)
          )
        },
        opened: { [preferences] in preferences.shared.opened($0, at: now()) },
        dial: dialling,
        rule: ReconnectRule(),
        awake: .activities,
        clipboard: { .live() },
        arriving: { _ in arriving() },
        bringAlone: .anything,
        surface: .pane(pane),
        present: { asks.present() },
        download: { asks.download() },
        changed: { asks.changed() },
        firstPicture: nil,
        soundOutput: .live
      ),
      clock: clock
    )
    self.visit = visit
    saving.visit = visit
    let underWay = follow { [weak visit] in
      visit?.shown.map { !$0.ended } ?? false
    } apply: { [weak self] underWay in
      self?.visitMoved(underWay: underWay)
    }
    // The pane asks for the other Mac's focus through the visit, and takes a caret only once the display asked for
    // has drawn, keeping one told once the other Mac started it; Zoom to Type, turned on or off in Settings, acts at
    // once.
    pane.focusWanted = { [weak visit] in visit?.wantFocus($0) }
    pane.placesInput = { [weak visit] in visit?.placesInput ?? false }
    pane.startedAsked = { [weak visit] in visit?.startedAsked ?? false }
    // The zoom is kept for each of the shown Mac's displays, and opens there again.
    pane.keptZoom = { [weak visit, preferences] display in
      visit?.shown.flatMap { preferences.zooms[$0.choiceID]?[String(display)] }
    }
    pane.keepZoom = { [weak visit, preferences] display, kept in
      if let mac = visit?.shown?.choiceID {
        preferences.zooms[mac, default: [:]][String(display)] = kept
      }
    }
    let zoomsToType = follow { [weak preferences] in
      preferences?.zoomsToType ?? false
    } apply: { [weak pane] on in
      pane?.zoomsToType = on
    }
    // Save Energy, turned on or off in Settings, acts at once.
    let saveEnergy = follow { [weak preferences] in
      preferences?.saveEnergy ?? true
    } apply: { [weak saving] _ in
      saving?.save()
    }
    // So does Show stats, on the picture that is open.
    let showStats = follow { [weak preferences] in
      preferences?.showStats ?? false
    } apply: { [weak visit] shown in
      visit?.showStats(shown)
    }
    followings = [underWay, zoomsToType, saveEnergy, showStats]
  }

  // Nothing is followed once the controller goes, and this Mac's signals stop with it, even where the visit ended
  // only just before, so the turn that would have stopped them never comes.
  isolated deinit {
    for following in followings {
      following.stop()
    }
    saving.stop()
  }

  /// What the visit shows of what this Mac saves: the stats card's lines, why it saves and the data the visit used, and
  /// no note on the picture, as Settings says what Save Energy does and the stats why it saves.
  ///
  /// - Parameter saving: What this Mac saves.
  /// - Returns: What the visit shows of it.
  static func shown(_ saving: SavingShown) -> SavingShown {
    var shown = saving
    shown.note = nil
    return shown
  }

  // This Mac's signals are followed from a visit's start until it ends, and not between visits.
  private func visitMoved(underWay: Bool) {
    if wasUnderWay, !underWay {
      saving.stop()
    } else if underWay, !wasUnderWay {
      saving.follow()
    }
    wasUnderWay = underWay
  }

  #if DEBUG
    /// Holds the links dialled so far for a while: nothing goes either way on them meanwhile, and a standby dialled
    /// during the hold connects as on a stalled path. A new hold replaces the one under way.
    ///
    /// - Parameter duration: How long.
    func holdLink(for duration: Duration) {
      fault.hold()
      // The hold lasts its time, then lets the links go on; a newer hold takes its place and ends instead.
      holding.start(for: duration) { [fault] in
        fault.release()
      }
    }
  #endif
}
