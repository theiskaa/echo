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

  @Test("asking for what the Mac copied takes the text it sends, though a copy was made here since the let go before")
  func bringTakesTextOverAnEarlierCopy() throws {
    let clipboard = FakeClipboard()
    let input = VisitInput(clipboard: clipboard.seam) { _ in }
    input.input(.letGo(LetGo()))
    clipboard.copy(.text(try #require(ClipboardText("copied here before"))))
    input.bring()
    let text = try #require(ClipboardText("copied on the Mac"))
    #expect(input.write(text))
    input.bring()
    clipboard.copy(.text(try #require(ClipboardText("copied here after"))))
    #expect(!input.write(text))
    #expect(clipboard.written == [text])
  }
}
