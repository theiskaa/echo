import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// Pastes dropped as control is let go or stops: what is given back to the clipboard, what is let go of, and what never
/// goes.
@MainActor
struct VisitInputDropTests {
  private static let onClipboard = FileEnd.landed(FileLanding(outcome: .onClipboard, name: "a.pdf"))
  private static let file = ClipboardCopy.files([URL(filePath: "/tmp/a.pdf")])

  // An input counting what it sent, the copies it pasted and the times it dropped their transfers.
  @MainActor
  private struct Pasting {
    let input: VisitInput
    let sent = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let dropped = Recorder<Void>()

    init(on clipboard: FakeClipboard) {
      let (sent, pasted, dropped) = (sent, pasted, dropped)
      input = VisitInput(
        clipboard: clipboard.seam,
        pasting: { copy in pasted.record(copy.copy) },
        dropPastes: { dropped.record(()) },
        send: { sent.record($0) }
      )
    }
  }

  @Test("a ⌘V after a let go waits for the files it dropped to end, then sends them again only if they didn't paste")
  func droppedFilesGoAgainByTheirEnd() async throws {
    let clipboard = FakeClipboard()
    let pasting = Pasting(on: clipboard)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let move = InputMessage.pointer(try #require(Pointer(x: 10, y: 10, buttons: [])))
    pasting.input.paste(paste)
    await eventually { pasting.pasted.all.count == 1 }
    pasting.input.input(.letGo(LetGo()))
    pasting.input.paste(paste)
    pasting.input.input(move)
    await settle()
    #expect(pasting.sent.all == [.letGo(LetGo())])
    pasting.input.pasteEnded(1, .cut)
    await eventually { pasting.pasted.all.count == 2 }
    #expect(pasting.sent.all == [.letGo(LetGo()), move])
    pasting.input.input(.letGo(LetGo()))
    pasting.input.paste(paste)
    pasting.input.pasteEnded(2, Self.onClipboard)
    await eventually { pasting.sent.all.count == 4 }
    #expect(pasting.sent.all == [.letGo(LetGo()), move, .letGo(LetGo()), .key(paste)])
    #expect(pasting.pasted.all.count == 2)
  }

  @Test("as the device stops holding the Mac with files on their way, keys held come up and the let go waits for them")
  func letGoWaitsForFilesOnTheirWay() async throws {
    for back in [false, true] {
      let clipboard = FakeClipboard()
      let pasting = Pasting(on: clipboard)
      let a = try #require(Key(code: 0, down: true, modifiers: []))
      let up = try #require(Key(code: 0, down: false, modifiers: []))
      let paste = try #require(Key(code: 9, down: true, modifiers: .command))
      pasting.input.hold(true)
      pasting.input.input(.key(a))
      clipboard.copy(Self.file)
      pasting.input.paste(paste)
      await eventually { pasting.pasted.all.count == 1 }
      #expect(!pasting.input.hold(false))
      if back {
        pasting.input.hold(true)
      }
      #expect(pasting.sent.all == [.key(a), .key(up)], "back: \(back)")
      #expect(pasting.dropped.all.isEmpty, "back: \(back)")
      pasting.input.pasteEnded(1, Self.onClipboard)
      let after: [InputMessage] = back ? [] : [.letGo(LetGo())]
      #expect(pasting.sent.all == [.key(a), .key(up)] + after, "back: \(back)")
    }
  }

  @Test("as the device stops holding the Mac for good, files on their way are dropped and the let go goes at once")
  func letGoForGood() async throws {
    for owedFirst in [false, true] {
      let clipboard = FakeClipboard()
      let pasting = Pasting(on: clipboard)
      let paste = try #require(Key(code: 9, down: true, modifiers: .command))
      pasting.input.hold(true)
      clipboard.copy(Self.file)
      pasting.input.paste(paste)
      await eventually { pasting.pasted.all.count == 1 }
      if owedFirst {
        #expect(!pasting.input.hold(false))
      }
      #expect(pasting.input.hold(false, forGood: true), "owed first: \(owedFirst)")
      #expect(pasting.sent.all == [.letGo(LetGo())], "owed first: \(owedFirst)")
      #expect(pasting.dropped.all.count == 1, "owed first: \(owedFirst)")
      #expect(!pasting.input.owesLetGo)
    }
  }

  @Test("text copied on the Mac as the let go waits behind files goes on, unless something was copied here since")
  func textAsMadeWhileOwed() async throws {
    let text = try #require(ClipboardText("copied on the Mac"))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    for copiedHere in [false, true] {
      let clipboard = FakeClipboard()
      let pasting = Pasting(on: clipboard)
      pasting.input.hold(true)
      clipboard.copy(Self.file)
      pasting.input.paste(paste)
      await eventually { pasting.pasted.all.count == 1 }
      #expect(!pasting.input.hold(false))
      #expect(pasting.input.owesLetGo)
      if copiedHere {
        clipboard.copy(.text(try #require(ClipboardText("copied here"))))
      }
      #expect(pasting.input.write(text, asMade: true) == !copiedHere, "copied here: \(copiedHere)")
    }
  }

  @Test("a let go owed behind files that control stopping sends at once counts the clipboard as it was owed")
  func owedLetGoKeepsItsCount() async throws {
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    for released in [false, true] {
      let clipboard = FakeClipboard()
      let pasting = Pasting(on: clipboard)
      pasting.input.hold(true)
      clipboard.copy(Self.file)
      pasting.input.paste(paste)
      await eventually { pasting.pasted.all.count == 1 }
      #expect(!pasting.input.hold(false))
      let owed = clipboard.count
      clipboard.copy(.text(try #require(ClipboardText("copied here after"))))
      if released {
        pasting.input.release()
      } else {
        #expect(pasting.input.controlStopped())
      }
      #expect(pasting.input.released == owed, "released: \(released)")
    }
  }

  @Test("a held key's repeat goes nowhere once its up went as the let go waited behind files, nor after the let go")
  func noRepeatAfterOwedUp() async throws {
    let clipboard = FakeClipboard()
    let pasting = Pasting(on: clipboard)
    let delete = try #require(Key(code: 51, down: true, modifiers: []))
    let up = try #require(Key(code: 51, down: false, modifiers: []))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    pasting.input.hold(true)
    pasting.input.input(.key(delete))
    pasting.input.repeated(delete)
    clipboard.copy(Self.file)
    pasting.input.paste(paste)
    await eventually { pasting.pasted.all.count == 1 }
    pasting.input.hold(false)
    pasting.input.repeated(delete)
    pasting.input.pasteEnded(1, Self.onClipboard)
    pasting.input.repeated(delete)
    #expect(pasting.sent.all == [.key(delete), .key(delete), .key(up), .letGo(LetGo())])
  }

  @Test("a button held as the let go waits behind files comes up where the pointer last was, by a pause or a let go")
  func buttonUpWhenOwed() async throws {
    let down = try #require(Click(button: Click.primary, down: true, count: 1, x: 10, y: 10))
    let move = try #require(Pointer(x: 20, y: 30, buttons: .left))
    let up = try #require(Click(button: Click.primary, down: false, count: 1, x: 20, y: 30))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    for paused in [false, true] {
      let clipboard = FakeClipboard()
      let pasting = Pasting(on: clipboard)
      // A pause stops control as the device holds the Mac no more, or never did.
      pasting.input.hold(!paused)
      pasting.input.input(.click(down))
      pasting.input.input(.pointer(move))
      clipboard.copy(Self.file)
      pasting.input.paste(paste)
      await eventually { pasting.pasted.all.count == 1 }
      if paused {
        #expect(!pasting.input.controlStopped(returns: true))
      } else {
        #expect(!pasting.input.hold(false))
      }
      #expect(pasting.sent.all == [.click(down), .pointer(move), .click(up)], "paused: \(paused)")
    }
  }

  @Test("a let go lets go of a copy read for a ⌘V still waiting its turn, and gives it back to the clipboard")
  func letGoLetsWaitingCopyGo() async throws {
    let clipboard = FakeClipboard()
    let pasting = Pasting(on: clipboard)
    let text = try #require(ClipboardText("first"))
    let done = Recorder<Void>()
    let taking = Recorder<Void>()
    let (own, hand) = AsyncStream<Void>.makeStream()
    let held = HeldCopy(number: 0) {
      taking.record(())
      for await _ in own {
        break
      }
      return PasteCopy(.text(text)) { done.record(()) }
    }
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    pasting.input.paste(paste, copy: held)
    clipboard.copy(Self.file)
    pasting.input.paste(paste)
    await eventually { taking.all.count == 1 }
    pasting.input.input(.letGo(LetGo()))
    hand.yield()
    await eventually { done.all.count == 1 }
    #expect(pasting.sent.all == [.letGo(LetGo())])
    #expect(pasting.pasted.all.isEmpty)
    hand.finish()
  }
}
