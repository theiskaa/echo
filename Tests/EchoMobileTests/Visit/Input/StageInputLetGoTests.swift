import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMobile

/// The stage lets go of the Mac as the Mac's own window does: once as it stops holding the Mac, whether control stopped
/// or the stage's window left the front, so the Mac answers with what was copied there; never while the person only
/// watches.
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

  @Test("the window leaving the front while controlling sends exactly one let go, and control goes on")
  func windowResigns() {
    let (input, sent) = StageInput.controlling()
    input.leaveFront(in: picture)
    #expect(sent.all == [letGo])
    #expect(input.controlling)
  }

  @Test("the window leaving the front while watching sends nothing")
  func watchingSendsNothing() {
    let (input, sent) = StageInput.kept()
    input.show(.watching)
    input.leaveFront(in: picture)
    #expect(sent.all.isEmpty)
  }

  @Test("the window leaving the front and control stopping together send one let go, in either order")
  func togetherOnce() {
    let (first, firstSent) = StageInput.controlling()
    first.leaveFront(in: picture)
    first.keyChanged(false, for: first)
    #expect(!first.controlling)
    #expect(firstSent.all == [letGo])
    let (second, secondSent) = StageInput.controlling()
    second.keyChanged(false, for: second)
    second.leaveFront(in: picture)
    #expect(secondSent.all == [letGo])
  }

  @Test("the window leaving the front again lets go only once it came back to the front between")
  func againAfterComingBack() {
    let (input, sent) = StageInput.controlling()
    input.leaveFront(in: picture)
    input.leaveFront(in: picture)
    input.systemAction(.missionControl)
    #expect(sent.all.filter { $0 == letGo }.count == 1)
    input.comeToFront()
    input.leaveFront(in: picture)
    #expect(sent.all.filter { $0 == letGo }.count == 2)
    #expect(sent.all.last == letGo)
  }

  @Test("the scene going inactive while the window is out of front lets go only the once")
  func outOfFrontThenInactive() {
    let (input, sent) = StageInput.controlling()
    input.leaveFront(in: picture)
    input.activeChanged(false)
    input.activeChanged(true)
    #expect(sent.all == [letGo])
  }

  @Test("a new visit's first let go goes, whatever the visit before sent last")
  func newVisitLetsGo() {
    let (input, sent) = StageInput.controlling()
    input.leaveFront(in: picture)
    let next = Recorder<InputMessage>()
    input.begin(VisitInput(clipboard: input.clipboard.reader(), send: { next.record($0) }))
    input.comeToFront()
    input.show(.controlling)
    input.leaveFront(in: picture)
    #expect(sent.all == [letGo])
    #expect(next.all == [letGo])
  }
}
