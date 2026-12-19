import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct VisitWaitTests {
  private let display = DisplayInfo(
    id: 1,
    name: "Built-in Retina Display",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )

  private func watching(_ notice: Notice? = nil, drawn: Bool = true) -> Watching {
    var watching = Watching(name: "work")
    watching.display = display
    watching.pictureShown = drawn
    if let notice {
      watching.note(notice)
    }
    return watching
  }

  @Test("connecting is a wait, and a silent Mac is the same wait as a reconnect; a picture, a code or an end is not")
  func waits() {
    #expect(VisitWait(.connecting) == .connecting)
    #expect(VisitWait(.connected(watching(drawn: false))) == .connecting)
    #expect(VisitWait(.reconnecting(watching())) == .reconnecting)
    var silent = watching()
    silent.silent = true
    #expect(VisitWait(.connected(silent)) == .reconnecting)
    #expect(VisitWait.connecting.reconnectingAfter == nil)
    #expect(VisitWait.reconnecting.reconnectingAfter == VisitWait.reconnectingChip)
    #expect(VisitWait(.connected(watching())) == nil)
    #expect(VisitWait(.connected(watching(.locked))) == nil)
    #expect(VisitWait(.connected(watching(.screenRecordingOff, drawn: false))) == nil)
    #expect(VisitWait(.waiting(SampleCode.code, matched: false)) == nil)
    #expect(VisitWait(.ended(.stopped)) == nil)
    var quitting = watching(.screenRecordingOff, drawn: false)
    quitting.note(.ended)
    #expect(VisitWait(.reconnecting(quitting)) == nil)
  }

  @Test("a reconnect that got in but hasn't drawn is still the same wait")
  func reconnectThatGotIn() {
    let paused = watching()
    let shown = ViewerPresenter.shown(.connected(watching(drawn: false)), paused: paused)
    #expect(VisitWait(shown) == .reconnecting)
  }
}
