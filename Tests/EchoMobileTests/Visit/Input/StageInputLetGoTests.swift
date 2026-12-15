import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMobile

/// The stage lets go of the Mac as the Mac's own window does: as control stops, and as the stage's window stops being
/// key, once each, so the Mac answers with what was copied there; never while the person only watches.
@MainActor
struct StageInputLetGoTests {
  private let picture = CGSize(width: 400, height: 300)
  private let letGo = InputMessage.letGo(LetGo())

  @Test("control stopping sends exactly one let go")
  func controlStops() {
    let (input, sent) = StageInput.controlling()
    input.draw(.studio(.watching))
    #expect(sent.all == [letGo])
  }

  @Test("the window stopping being key while controlling sends exactly one let go, and control goes on")
  func windowResigns() {
    let (input, sent) = StageInput.controlling()
    input.windowResignedKey(in: picture)
    #expect(sent.all == [letGo])
    #expect(input.controlling)
  }

  @Test("the window stopping being key while watching sends nothing")
  func watchingSendsNothing() {
    let (input, sent) = StageInput.kept()
    input.show(.watching)
    input.windowResignedKey(in: picture)
    #expect(sent.all.isEmpty)
  }

  @Test("the window stopping being key and control stopping together send one let go, in either order")
  func togetherOnce() {
    let (first, firstSent) = StageInput.controlling()
    first.windowResignedKey(in: picture)
    first.keyChanged(false, for: first)
    #expect(!first.controlling)
    #expect(firstSent.all == [letGo])
    let (second, secondSent) = StageInput.controlling()
    second.keyChanged(false, for: second)
    second.windowResignedKey(in: picture)
    #expect(secondSent.all == [letGo])
  }

  @Test("the window stopping being key again sends another let go only once something went to the Mac since")
  func againAfterInput() throws {
    let (input, sent) = StageInput.controlling()
    input.windowResignedKey(in: picture)
    input.windowResignedKey(in: picture)
    #expect(sent.all == [letGo])
    input.systemAction(.missionControl)
    input.windowResignedKey(in: picture)
    #expect(sent.all.filter { $0 == letGo }.count == 2)
    #expect(sent.all.last == letGo)
  }

  @Test("a new visit's first let go goes, whatever the visit before sent last")
  func newVisitLetsGo() {
    let (input, sent) = StageInput.controlling()
    input.windowResignedKey(in: picture)
    let next = Recorder<InputMessage>()
    input.begin(VisitInput(clipboard: input.clipboard.reader(), send: { next.record($0) }))
    input.show(.controlling)
    input.windowResignedKey(in: picture)
    #expect(sent.all == [letGo])
    #expect(next.all == [letGo])
  }
}
