import EchoLink
import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Observation
import QuartzCore

@testable import EchoFront

/// A front end that keeps, in order, what a visit asks of it: of its picture's surface, and to bring the window
/// forward, note a Mac opened or read the paired Macs again. The picture's layer and renderer are real; each dial takes
/// the next of the outcomes given, and a dial past them finds nobody, unless a test dials its own way. The person's
/// choices change as a test sets them.
@MainActor
@Observable
final class RecordedFront {
  /// One thing a visit asked.
  enum Call: Equatable {
    case present
    case opened(String)
    case download
    case changed
    case renderer
    case begin
    case end
    case newSession
    case display(UInt32)
    case scale(ViewerScale)
    case cover(Bool)
    case askForPicture
    case draw(Drawn)
    case endDrag
    case dragOut
  }

  /// What a drawn chrome says of the steps a test takes: where the visit has got to, the scale, the stats and the
  /// display named. What time and the link's own pace change, such as Connecting shown after a moment or the round
  /// trip, is left out.
  struct Drawn: Equatable {
    var status: String
    var scale: ViewerScale
    var showsStats: Bool
    var display: String?
  }

  /// Everything asked so far. A draw that says nothing new of the steps since the last draw is left out, so the calls
  /// never hang on how fast a test runs.
  @ObservationIgnored private(set) var calls: [Call] = []
  /// Whether the picture draws the other Mac's pointer itself, as fingers on glass need, set before the front is given.
  @ObservationIgnored var drawsPointer = false
  /// What a visit keeps awake, set before the front is given: the system's activities unless a test says.
  @ObservationIgnored var awake = AwakeRule.activities
  /// The other Mac's pointer's shapes drawn so far, while the picture draws the pointer.
  @ObservationIgnored private(set) var shapes: [PointerShape] = []
  /// How the other Mac repeats a held key, each time a visit said, in order.
  @ObservationIgnored private(set) var paces: [KeyRepeatPace] = []
  /// Whether the picture stands its layer over each generation's part of the display, set before the front is given:
  /// only over a generation of the display it shows, as a stage does.
  @ObservationIgnored var placesGenerations = false
  /// The generations the layer was stood over so far, while it stands over each.
  @ObservationIgnored private(set) var placed: [UInt32] = []
  /// The session the pictures were numbered in as each of ``placed`` was stood over, as ``kept`` counts them.
  @ObservationIgnored private(set) var placedSessions: [Int] = []
  /// The picture last drawn, kept as a front end keeps it, its sessions told apart as each session's gate stands.
  let kept = DrawnPicture()
  /// Each visit's count to its first picture, as it drew.
  @ObservationIgnored private(set) var firstPictures: [FirstPicture] = []
  /// Whether the device asks the Macs for their tailnets' Macs, as one that can't read Tailscale itself does, set
  /// before the front is given.
  @ObservationIgnored var asksTailnet = false
  /// The tailnets' Macs kept so far, each list with the key of the Mac that told it, while the device asks.
  @ObservationIgnored private(set) var tailnets: [TailnetHeard] = []
  /// This device's clipboard, which every input of every visit reads and writes.
  @ObservationIgnored let clipboard = FakeClipboard()
  /// Where what the other Mac sends arrives, in memory under `/in`, kept where it is, while ``arrives`` says so.
  @ObservationIgnored let arrived = FileTree()
  /// Whether what the other Mac sends may arrive, set before the front is given: refused unless a test says.
  @ObservationIgnored var arrives = false
  /// What comes here by itself: what a Mac takes, unless a test plays an iPhone or iPad.
  @ObservationIgnored var alone = BringAlone.anything
  /// How a switch between watching and controlling is published, set before the front is given: plainly, as on a Mac,
  /// unless a test says.
  @ObservationIgnored var switching: (@MainActor @Sendable (() -> Void) -> Void)?
  /// How many times a visit read ``facts``, as it does for each chrome it builds, the files drawn over it among them.
  @ObservationIgnored private(set) var factsRead = 0
  /// This device's name and the person's choices, as the visit reads them now.
  var facts = VisitFacts(
    name: "Home",
    here: .mac,
    looks: MacLooks(),
    showsStats: false,
    shortcut: ControlShortcut(keyCode: KeyCode.escape, character: KeyCharacters.escape, modifiers: .command),
    keptDisplays: [:]
  )

  private let identity: Identity
  private let store: PairedMacsStore
  @ObservationIgnored private var dials: [Result<Link, LinkError>]
  @ObservationIgnored private var dialling: ViewerSession.Dial?
  @ObservationIgnored private let layer = CAMetalLayer()
  @ObservationIgnored private var drawn: Drawn?

  /// A front end for this device.
  ///
  /// - Parameters:
  ///   - identity: This device's certificate.
  ///   - store: Its paired Macs.
  ///   - dials: What each dial finds, in turn.
  init(identity: Identity, store: PairedMacsStore, dials: [Result<Link, LinkError>]) {
    self.identity = identity
    self.store = store
    self.dials = dials
    PictureLayer.setUp(layer)
    // The size of the sample picture, as a window's layer has one: a layer of no size has no drawable to take it.
    layer.drawableSize = CGSize(width: 64, height: 64)
  }

  /// A front end for this device whose dials go as `dial` says.
  ///
  /// - Parameters:
  ///   - identity: This device's certificate.
  ///   - store: Its paired Macs.
  ///   - dial: How each dial goes.
  convenience init(identity: Identity, store: PairedMacsStore, dial: @escaping ViewerSession.Dial) {
    self.init(identity: identity, store: store, dials: [])
    dialling = dial
  }

  /// What the visit is given.
  var front: VisitFront {
    let inTurn: ViewerSession.Dial = { [self] _, name, _, _, _ async throws(LinkError) in
      let next = await dial(name)
      return try next.get()
    }
    var drawing: (@MainActor @Sendable (PointerShape) -> Void)?
    if drawsPointer {
      drawing = { [self] in shapes.append($0) }
    }
    var keeping: (@MainActor @Sendable (KeyHash, [TailnetMac]) -> Void)?
    if asksTailnet {
      keeping = { [self] in tailnets.append(TailnetHeard(key: $0, macs: $1)) }
    }
    var placing: (@MainActor @Sendable (StreamStarted) -> Bool)?
    if placesGenerations {
      placing = { [self] started in
        guard shown == nil || shown == started.display else {
          return false
        }
        placed.append(started.generation)
        placedSessions.append(kept.session)
        return true
      }
    }
    return VisitFront(
      identity: identity,
      store: store,
      facts: { [self] in
        factsRead += 1
        return facts
      },
      opened: { [self] in record(.opened($0)) },
      keepDisplay: { [self] in facts.keptDisplays[$0] = $1 },
      dial: dialling ?? inTurn,
      rule: ReconnectRule(),
      awake: awake,
      clipboard: { [clipboard] in clipboard.seam },
      arriving: { [self] _ in arrives ? arrivalFolder : .refusing },
      bringAlone: alone,
      surface: VisitSurface(
        renderer: { [self] in
          record(.renderer)
          return await PictureRenderer(layer: layer) { [kept] in kept.drew($0, $1) }
        },
        begin: { [self] _ in record(.begin) },
        end: { [self] in record(.end) },
        newSession: { [self] in record(.newSession) },
        display: { [self] in record(.display($0.id)) },
        scale: { [self] in record(.scale($0)) },
        cover: { [self] in record(.cover($0)) },
        askForPicture: { [self] in record(.askForPicture) },
        draw: { [self] in draw($0) },
        endDrag: { [self] in record(.endDrag) },
        dragOut: { [self] _, _ in record(.dragOut) },
        keyRepeat: { [self] in paces.append($0) },
        pointerShape: drawing,
        started: placing,
        sessionPictures: { [kept] in kept.newSession() }
      ),
      present: { [self] in record(.present) },
      download: { [self] in record(.download) },
      changed: { [self] in record(.changed) },
      firstPicture: { [self] in firstPictures.append($0) },
      tailnetMacs: keeping,
      switching: switching
    )
  }

  private func dial(_ name: String) -> Result<Link, LinkError> {
    dials.isEmpty ? .failure(.unreachable(name)) : dials.removeFirst()
  }

  private func draw(_ chrome: ViewerChromeState) {
    let next = Drawn(
      status: chrome.status,
      scale: chrome.scale,
      showsStats: chrome.showsStats,
      display: chrome.shownDisplayName
    )
    guard next != drawn else {
      return
    }
    drawn = next
    record(.draw(next))
  }

  private func record(_ call: Call) {
    calls.append(call)
  }

  // The display the picture shows, as last told.
  private var shown: UInt32? {
    for call in calls.reversed() {
      if case .display(let id) = call {
        return id
      }
    }
    return nil
  }

  // A folder in ``arrived``, under `/in`, keeping what came where it is.
  private var arrivalFolder: ArrivalFolder {
    let tree = arrived
    return ArrivalFolder(
      room: { .max },
      arrival: { (tree.store(at: "/in"), URL(filePath: "/in")) },
      keep: { KeptItems(moved: $0) },
      reveal: { _ in },
      clear: {}
    )
  }
}
