import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// The display a visit asks for as the Mac's displays come and go: every change of it within a session waits for the
/// Mac's start that answers it, and a start the Mac has since gone on from never changes what is asked.
@MainActor
struct VisitStateSwitchTests {
  private let first = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
  private let second = DisplayInfo(id: 2, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
  private let third = DisplayInfo(id: 3, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)

  @Test("a display chosen that goes and comes back before the start of the one in its place never takes a press there")
  func goneAndBack() {
    var state = VisitState()
    var told = Told()
    var watching = Watching(name: "Studio")
    watching.describe(Displays(firstOf: [first, second]))
    Self.start(&watching, generation: 1, on: first, answering: 0, drawn: true)
    told.heard(state.connected(watching).ask, in: &state)
    told.heard(state.choose(display: second.id), in: &state)
    Self.start(&watching, generation: 2, on: second, answering: told.last, drawn: true)
    told.heard(state.connected(watching).ask, in: &state)
    #expect(state.placesInput)
    // B goes, and the first display is asked for in its place.
    watching.describe(Displays(firstOf: [first]))
    told.heard(state.connected(watching).ask, in: &state)
    #expect(told.displays.last == first.id)
    #expect(!state.placesInput)
    // B comes back before the Mac's start of the first: its picture of B is of a start the Mac has gone on from.
    watching.describe(Displays(firstOf: [first, second]))
    told.heard(state.connected(watching).ask, in: &state)
    #expect(told.displays.last == second.id)
    #expect(state.displaySwitch?.display == second.id)
    #expect(!state.placesInput)
    Self.start(&watching, generation: 3, on: first, answering: told.last - 1, drawn: true)
    told.heard(state.connected(watching).ask, in: &state)
    #expect(!state.placesInput)
    Self.start(&watching, generation: 4, on: second, answering: told.last, drawn: true)
    told.heard(state.connected(watching).ask, in: &state)
    #expect(state.placesInput)
    #expect(state.displaySwitch == nil)
  }

  @Test("a display asked in place of one unplugged, its viewport still held, outlasts a start of another that answers")
  func fallbackHeldOutlastsAnotherStart() {
    var state = VisitState()
    var watching = Watching(name: "Studio")
    watching.describe(Displays(firstOf: [first, second, third]))
    Self.start(&watching, generation: 1, on: first, answering: 0, drawn: true)
    _ = state.connected(watching)
    state.toldViewport(1)
    // B goes out as 2; then C is chosen while the window holds what it tells, so C's viewport waits.
    _ = state.choose(display: second.id)
    state.toldViewport(2)
    _ = state.choose(display: third.id)
    // C goes, and the first display is asked in its place, its viewport held too.
    watching.describe(Displays(firstOf: [first, second]))
    #expect(state.connected(watching).ask?.display == first)
    // B's start, answering 2, comes before the window tells anything.
    Self.start(&watching, generation: 2, on: second, answering: 2, drawn: true)
    #expect(state.connected(watching).ask == nil)
    #expect(state.requested == first.id)
    #expect(state.displaySwitch?.display == first.id)
    #expect(state.pendingSwitch?.ask == 2)
    #expect(!state.placesInput)
    // The window tells the first display's viewport, and its start settles the switch.
    state.toldViewport(3)
    Self.start(&watching, generation: 3, on: first, answering: 3, drawn: true)
    _ = state.connected(watching)
    #expect(state.requested == first.id)
    #expect(state.placesInput)
    #expect(state.displaySwitch == nil)
  }

  @Test("a display asked for in place of one unplugged holds while starts the Mac has gone on from come, and settles")
  func unpluggedWhileStarting() {
    var state = VisitState()
    var told = Told()
    var watching = Watching(name: "Studio")
    watching.describe(Displays(firstOf: [first, second, third]))
    Self.start(&watching, generation: 1, on: first, answering: 0, drawn: true)
    told.heard(state.connected(watching).ask, in: &state)
    // B, then C.
    told.heard(state.choose(display: second.id), in: &state)
    let askedSecond = told.last
    told.heard(state.choose(display: third.id), in: &state)
    // C is unplugged while B starts, and the list comes first: the first display is asked for in its place.
    watching.describe(Displays(firstOf: [first, second]))
    told.heard(state.connected(watching).ask, in: &state)
    #expect(told.displays.last == first.id)
    let askedFirst = told.last
    // B's start, which the Mac has gone on from, changes nothing asked.
    Self.start(&watching, generation: 2, on: second, answering: askedSecond, drawn: true)
    let count = told.displays.count
    told.heard(state.connected(watching).ask, in: &state)
    #expect(told.displays.count == count)
    #expect(!state.placesInput)
    // The start of the first display that answers it settles it.
    Self.start(&watching, generation: 3, on: first, answering: askedFirst, drawn: true)
    told.heard(state.connected(watching).ask, in: &state)
    told.heard(state.connected(watching).ask, in: &state)
    #expect(told.displays.count == count)
    #expect(state.placesInput)
    #expect(state.displaySwitch == nil)
  }

  // The Mac starts the picture of `display` for the viewport numbered `answering`, and its first picture draws or not.
  private static func start(
    _ watching: inout Watching,
    generation: UInt32,
    on display: DisplayInfo,
    answering: UInt32,
    drawn: Bool
  ) {
    if drawn {
      watching.drawnGeneration = generation
      watching.pictureShown = true
    }
    watching.pictureStarted(
      StreamStarted(generation: generation, display: display.id, width: 64, height: 64, answers: answering)
    )
  }

  // The viewports the window tells for what is asked of it, numbered as a session numbers them: a display asked for
  // again at the size it was told at goes no more.
  private struct Told {
    private(set) var displays: [UInt32] = []
    private(set) var last: UInt32 = 0

    mutating func heard(_ ask: DisplayAsk?, in state: inout VisitState) {
      guard let ask, ask.display.id != displays.last else {
        return
      }
      displays.append(ask.display.id)
      last += 1
      state.toldViewport(last)
    }
  }
}
