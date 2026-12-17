import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

extension VisitInputTests {
  @Test("asking for what the Mac copied lets go at once, told as asked, and every other let go is told as not asked")
  func bringLetsGoAsked() {
    let sent = Recorder<InputMessage>()
    let told = Recorder<Bool>()
    let clipboard = FakeClipboard(asks: true)
    let input = VisitInput(
      clipboard: clipboard.seam,
      lettingGo: { asked, _ in told.record(asked) },
      send: { sent.record($0) }
    )
    input.bring()
    input.input(.letGo(LetGo()))
    input.tookControl()
    input.release()
    #expect(sent.all == [.letGo(LetGo()), .letGo(LetGo()), .letGo(LetGo())])
    #expect(told.all == [true, false, false])
  }

  @Test("a let go is told before it goes, so what the Mac offers after it is judged by it")
  func letGoToldFirst() {
    let order = Recorder<String>()
    let clipboard = FakeClipboard(asks: true)
    let input = VisitInput(
      clipboard: clipboard.seam,
      lettingGo: { _, _ in order.record("told") },
      send: { _ in order.record("sent") }
    )
    input.bring()
    #expect(order.all == ["told", "sent"])
  }
}
