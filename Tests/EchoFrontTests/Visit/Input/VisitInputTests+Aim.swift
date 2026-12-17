import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoFront

extension VisitInputTests {
  @Test("input behind a ⌘V being read keeps the place it was aimed at as it came, though another display shows by then")
  func aimedAsItCame() async throws {
    let recorder = Recorder<InputMessage>()
    let clipboard = FakeClipboard()
    let place = Mutex<UInt32>(1)
    let input = VisitInput(
      clipboard: clipboard.seam,
      aim: { message in message.placed(place.withLock { $0 }) },
      send: { recorder.record($0) }
    )
    let text = try #require(ClipboardText("copied here"))
    clipboard.copy(.text(text))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    let press = InputMessage.click(try #require(Click(button: 0, down: true, count: 1, x: 10, y: 10)))
    input.input(press)
    // Another display shows, at another place, while the ⌘V's copy is still read.
    place.withLock { $0 = 2 }
    await eventually { recorder.all.count == 2 }
    #expect(recorder.all == [.paste(PastedText(text, key: paste)), press.placed(1)])
  }

  @Test("input that lands nowhere as it comes is never sent, even once the ⌘V it waited behind goes")
  func droppedAsItCame() async throws {
    let recorder = Recorder<InputMessage>()
    let clipboard = FakeClipboard()
    let input = VisitInput(
      clipboard: clipboard.seam,
      aim: { message in message.place == nil ? message : nil },
      send: { recorder.record($0) }
    )
    let text = try #require(ClipboardText("copied here"))
    clipboard.copy(.text(text))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    #expect(!input.input(.click(try #require(Click(button: 0, down: true, count: 1, x: 10, y: 10)))))
    let key = try #require(Key(code: 0, down: true, modifiers: []))
    #expect(input.input(.key(key)))
    await eventually { recorder.all.count == 2 }
    #expect(recorder.all == [.paste(PastedText(text, key: paste)), .key(key)])
  }

  @Test("input that lands nowhere sends nothing, so a let go after it keeps a copy made here after the first")
  func droppedKeepsNewerCopy() throws {
    let clipboard = FakeClipboard()
    let input = VisitInput(
      clipboard: clipboard.seam,
      aim: { message in message.place == nil ? message : nil },
      send: { _ in }
    )
    input.input(.letGo(LetGo()))
    clipboard.copy(.text(try #require(ClipboardText("newer here"))))
    input.input(.pointer(try #require(Pointer(x: 10, y: 10, buttons: []))))
    input.input(.letGo(LetGo()))
    #expect(!input.write(try #require(ClipboardText("from the Mac"))))
    #expect(clipboard.written.isEmpty)
  }
}
