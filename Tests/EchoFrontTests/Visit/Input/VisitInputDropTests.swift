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
  @Test("a ⌘V after a let go waits for the files it dropped to end, then sends them again only if they didn't paste")
  func droppedFilesGoAgainByTheirEnd() async throws {
    let pasting = try FilePaste()
    pasting.clipboard.copy(FilePaste.file)
    let move = InputMessage.pointer(try #require(Pointer(x: 10, y: 10, buttons: [])))
    pasting.input.paste(pasting.key)
    await eventually { pasting.pasted.all.count == 1 }
    pasting.input.input(.letGo(LetGo()))
    pasting.input.paste(pasting.key)
    pasting.input.input(move)
    await settle()
    #expect(pasting.sent.all == [.letGo(LetGo())])
    pasting.input.pasteEnded(1, .cut)
    await eventually { pasting.pasted.all.count == 2 }
    #expect(pasting.sent.all == [.letGo(LetGo()), move])
    pasting.input.input(.letGo(LetGo()))
    pasting.input.paste(pasting.key)
    pasting.input.pasteEnded(2, FilePaste.onClipboard)
    await eventually { pasting.sent.all.count == 4 }
    #expect(pasting.sent.all == [.letGo(LetGo()), move, .letGo(LetGo()), .key(pasting.key)])
    #expect(pasting.pasted.all.count == 2)
  }

  @Test("as the device stops holding the Mac with files on their way, keys held come up and the let go waits for them")
  func letGoWaitsForFilesOnTheirWay() async throws {
    for back in [false, true] {
      let pasting = try FilePaste()
      let a = try #require(Key(code: 0, down: true, modifiers: []))
      let up = try #require(Key(code: 0, down: false, modifiers: []))
      pasting.input.hold(true)
      pasting.input.input(.key(a))
      await pasting.pasteFile()
      #expect(!pasting.input.hold(false))
      if back {
        pasting.input.hold(true)
      }
      #expect(pasting.sent.all == [.key(a), .key(up)], "back: \(back)")
      #expect(pasting.dropped.all.isEmpty, "back: \(back)")
      pasting.input.pasteEnded(1, FilePaste.onClipboard)
      let after: [InputMessage] = back ? [] : [.letGo(LetGo())]
      #expect(pasting.sent.all == [.key(a), .key(up)] + after, "back: \(back)")
    }
  }

  @Test("as the device stops holding the Mac for good, files on their way are dropped and the let go goes at once")
  func letGoForGood() async throws {
    for owedFirst in [false, true] {
      let pasting = try FilePaste()
      pasting.input.hold(true)
      await pasting.pasteFile()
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
    for copiedHere in [false, true] {
      let pasting = try FilePaste()
      pasting.input.hold(true)
      await pasting.pasteFile()
      #expect(!pasting.input.hold(false))
      #expect(pasting.input.owesLetGo)
      if copiedHere {
        pasting.clipboard.copy(.text(try #require(ClipboardText("copied here"))))
      }
      #expect(pasting.input.write(text, asMade: true) == !copiedHere, "copied here: \(copiedHere)")
    }
  }

  @Test("a let go owed behind files that control stopping sends at once counts the clipboard as it was owed")
  func owedLetGoKeepsItsCount() async throws {
    for released in [false, true] {
      let pasting = try FilePaste()
      pasting.input.hold(true)
      await pasting.pasteFile()
      #expect(!pasting.input.hold(false))
      let owed = pasting.clipboard.count
      pasting.clipboard.copy(.text(try #require(ClipboardText("copied here after"))))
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
    let pasting = try FilePaste()
    let delete = try #require(Key(code: 51, down: true, modifiers: []))
    let up = try #require(Key(code: 51, down: false, modifiers: []))
    pasting.input.hold(true)
    pasting.input.input(.key(delete))
    pasting.input.repeated(delete)
    await pasting.pasteFile()
    pasting.input.hold(false)
    pasting.input.repeated(delete)
    pasting.input.pasteEnded(1, FilePaste.onClipboard)
    pasting.input.repeated(delete)
    #expect(pasting.sent.all == [.key(delete), .key(delete), .key(up), .letGo(LetGo())])
  }

  @Test("a button held as the let go waits behind files comes up where the pointer last was, by a pause or a let go")
  func buttonUpWhenOwed() async throws {
    let down = try #require(Click(button: Click.primary, down: true, count: 1, x: 10, y: 10))
    let move = try #require(Pointer(x: 20, y: 30, buttons: .left))
    let up = try #require(Click(button: Click.primary, down: false, count: 1, x: 20, y: 30))
    for paused in [false, true] {
      let pasting = try FilePaste()
      // A pause stops control as the device holds the Mac no more, or never did.
      pasting.input.hold(!paused)
      pasting.input.input(.click(down))
      pasting.input.input(.pointer(move))
      await pasting.pasteFile()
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
    let pasting = try FilePaste()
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
    pasting.input.paste(pasting.key, copy: held)
    pasting.clipboard.copy(FilePaste.file)
    pasting.input.paste(pasting.key)
    await eventually { taking.all.count == 1 }
    pasting.input.input(.letGo(LetGo()))
    hand.yield()
    await eventually { done.all.count == 1 }
    #expect(pasting.sent.all == [.letGo(LetGo())])
    #expect(pasting.pasted.all.isEmpty)
    hand.finish()
  }
}
