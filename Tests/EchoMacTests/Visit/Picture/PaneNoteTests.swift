import EchoFront
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoMac

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct PaneNoteTests {
  @Test("the note shows as control begins, holds its moment whatever is drawn meanwhile, then fades and says so")
  func holdsThenFades() async {
    let pauses = HeldPauses()
    let (fades, faded) = AsyncStream<Void>.makeStream()
    let note = PaneNote(hold: Hold { try await pauses.pause($0) }) { faded.yield() }
    #expect(!note.shows(over: chrome(.watching), hasScreen: false))
    #expect(note.shows(over: chrome(.controlling), hasScreen: false))
    await pauses.asked(for: Motion.noteHold)
    #expect(note.shows(over: chrome(.controlling), hasScreen: false))
    #expect(!note.shows(over: chrome(.watching), hasScreen: false))
    pauses.end(Motion.noteHold)
    for await _ in fades { break }
    #expect(!note.shows(over: chrome(.controlling), hasScreen: false))
  }

  @Test("a visit that ends takes the note's moment with it, and the next visit begins with no note showing")
  func endsWithTheVisit() async {
    let pauses = HeldPauses()
    var fades = 0
    let note = PaneNote(hold: Hold { try await pauses.pause($0) }) { fades += 1 }
    #expect(note.shows(over: chrome(.controlling), hasScreen: false))
    await pauses.asked(for: Motion.noteHold)
    note.pictureGone()
    #expect(pauses.holding(Motion.noteHold) == 0)
    note.newVisit()
    #expect(!note.shows(over: chrome(.watching), hasScreen: false))
    #expect(note.shows(over: chrome(.controlling), hasScreen: false))
    await pauses.asked(for: Motion.noteHold)
    #expect(fades == 0)
  }

  // A visit's chrome in `mode`, its picture drawn.
  private func chrome(_ mode: ViewerMode) -> ViewerChromeState {
    var watching = Watching(name: "Studio")
    watching.display = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 3456,
      pixelHeight: 2234,
      pointWidth: 1728,
      pointHeight: 1117
    )
    watching.pictureShown = true
    return ViewerPresenter.chrome(
      ChromeFacts(
        macs: VisitMacs(own: "Studio", id: "studio", thisDevice: "MacBook Pro", looks: MacLooks(), here: .mac),
        phase: .connected(watching),
        mode: mode,
        scale: .fit,
        showsStats: false,
        connectingShown: true,
        reconnectingShown: false,
        stillWaiting: false,
        passingNote: nil,
        pairAgainFailed: nil,
        routed: false,
        keys: "⌘Esc",
        keysCapped: "⌘ Esc"
      )
    )
  }
}
