import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputTests {
  private let picture = CGSize(width: 100, height: 100)
  private let inside = CGPoint(x: 10, y: 10)

  @Test("input goes to the Mac only while controlling, with the window key, the scene active and nothing over it")
  func routes() {
    let (input, _) = made()
    input.draw(.studio(.controlling))
    #expect(!input.controlling)
    input.keyChanged(true)
    #expect(!input.controlling)
    input.activeChanged(true)
    #expect(input.controlling)
    #expect(input.keys.isControlling)
    input.cover(true)
    #expect(!input.controlling)
    #expect(!input.keys.isControlling)
  }

  @Test("control stopping lets go of everything once: what the Mac holds, and what the stage's views have under way")
  func letsGoOnce() {
    let (input, sent) = made()
    let stopped = Recorder<Int>()
    input.stopped = { stopped.record(stopped.all.count) }
    takeControl(input)
    input.press(Click.primary, at: inside, in: picture, time: .zero)
    input.draw(.studio(.watching))
    #expect(sent.all.last == .letGo(LetGo()))
    #expect(sent.all.filter { $0 == .letGo(LetGo()) }.count == 1)
    #expect(stopped.all.count == 1)
    input.release(Click.primary, at: inside, in: picture)
    #expect(sent.all.last == .letGo(LetGo()))
  }

  @Test("a click while watching bounces Control rather than reaching the Mac")
  func clickWhileWatching() {
    let (input, sent) = made()
    let watched = Recorder<Int>()
    input.watched = { watched.record(watched.all.count) }
    input.draw(.studio(.watching))
    input.keyChanged(true)
    input.activeChanged(true)
    input.press(Click.primary, at: inside, in: picture, time: .zero)
    #expect(watched.all.count == 1)
    #expect(sent.all.isEmpty)
  }

  @Test("the stage takes the keys while a Mac it could control shows, watching too, but not while something covers it")
  func takesKeys() {
    let (input, _) = made()
    let taking = Recorder<Bool>()
    input.keysChanged = { taking.record($0) }
    input.draw(.studio(.watching))
    input.keyChanged(true)
    input.activeChanged(true)
    #expect(input.takesKeys)
    input.cover(true)
    #expect(!input.takesKeys)
    #expect(taking.all == [true, false])
  }

  // Input over a visit whose messages are kept, with a clipboard that holds nothing.
  private func made() -> (StageInput, Recorder<InputMessage>) {
    let clipboard = MobileClipboard(changeCount: { 0 }, isPrivate: { false }, read: { nil }, put: { _ in })
    let input = StageInput(clipboard: clipboard, clock: ManualClock())
    let sent = Recorder<InputMessage>()
    input.begin(ViewerInput(clipboard: .mobile(clipboard), send: { sent.record($0) }))
    return (input, sent)
  }

  private func takeControl(_ input: StageInput) {
    input.draw(.studio(.controlling))
    input.keyChanged(true)
    input.activeChanged(true)
  }
}
