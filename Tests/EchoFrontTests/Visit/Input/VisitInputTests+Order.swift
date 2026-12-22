import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

extension VisitInputTests {
  @Test(
    "text pasted while files are on their way waits for them to end, with its V's up after it, while the input after it goes on"
  )
  func textWaitsForFiles() async throws {
    let pasting = try FilePaste()
    let up = try #require(Key(code: 9, down: false, modifiers: []))
    let letter = try #require(Key(code: 0, down: true, modifiers: []))
    await pasting.pasteFile()
    pasting.input.input(.key(up))
    let text = try #require(ClipboardText("newer"))
    pasting.clipboard.copy(.text(text))
    pasting.input.paste(pasting.key)
    await settle()
    pasting.input.input(.key(up))
    pasting.input.input(.key(letter))
    #expect(pasting.sent.all == [.key(letter)])
    pasting.input.pasteEnded(1, FilePaste.onClipboard)
    #expect(pasting.sent.all == [.key(letter), .pasted(text, with: pasting.key), .key(up)])
  }

  @Test("files pasted behind text that waits for others go only once that text was sent")
  func filesWaitBehindText() async throws {
    let pasting = try FilePaste()
    await pasting.pasteFile()
    let text = try #require(ClipboardText("between"))
    pasting.clipboard.copy(.text(text))
    pasting.input.paste(pasting.key)
    await settle()
    let later = ClipboardCopy.files([URL(filePath: "/tmp/b.pdf")])
    pasting.clipboard.copy(later)
    pasting.input.paste(pasting.key)
    await settle()
    #expect(pasting.pasted.all == [FilePaste.file])
    #expect(pasting.sent.all.isEmpty)
    pasting.input.pasteEnded(1, FilePaste.onClipboard)
    await eventually { pasting.pasted.all.count == 2 }
    #expect(pasting.sent.all == [.pasted(text, with: pasting.key), .key(pasting.up)])
    #expect(pasting.pasted.all == [FilePaste.file, later])
  }

  @Test("a ⌘V with nothing new pressed behind text that waits for files goes after that text, never before it")
  func unchangedWaitsBehindText() async throws {
    let pasting = try FilePaste()
    await pasting.pasteFile()
    let text = try #require(ClipboardText("between"))
    pasting.clipboard.copy(.text(text))
    pasting.input.paste(pasting.key)
    pasting.input.paste(pasting.key)
    await settle()
    #expect(pasting.sent.all.isEmpty)
    pasting.input.pasteEnded(1, FilePaste.onClipboard)
    #expect(
      pasting.sent.all == [.pasted(text, with: pasting.key), .key(pasting.up), .key(pasting.key), .key(pasting.up)]
    )
  }

  @Test(
    "a paste that waited for files sends its V's up with the modifiers held as it goes, so a ⌘ let go while it waited is not left down there"
  )
  func waitedPasteComesUpAsHeldNow() async throws {
    let command = try #require(Key(code: 55, down: true, modifiers: .command))
    let commandUp = try #require(Key(code: 55, down: false, modifiers: []))
    let up = try #require(Key(code: 9, down: false, modifiers: []))
    let text = try #require(ClipboardText("newer"))
    for letGoOfV in [true, false] {
      let pasting = try FilePaste()
      pasting.input.input(.key(command))
      await pasting.pasteFile()
      pasting.input.input(.key(pasting.up))
      pasting.input.paste(text, with: pasting.key)
      if letGoOfV {
        pasting.input.input(.key(pasting.up))
      }
      pasting.input.input(.key(commandUp))
      pasting.input.pasteEnded(1, FilePaste.onClipboard)
      #expect(
        pasting.sent.all == [.key(command), .key(commandUp), .pasted(text, with: pasting.key), .key(up)],
        "V let go while it waited: \(letGoOfV)"
      )
    }
  }

  @Test("a paste that waited for files leaves ⌘ down there while ⌘'s up still waits behind a copy being read")
  func waitedPasteLeavesWhatItFound() async throws {
    let pasting = try FilePaste()
    let command = try #require(Key(code: 55, down: true, modifiers: .command))
    let commandUp = try #require(Key(code: 55, down: false, modifiers: []))
    let text = try #require(ClipboardText("newer"))
    pasting.input.input(.key(command))
    await pasting.pasteFile()
    pasting.input.input(.key(pasting.up))
    pasting.input.paste(text, with: pasting.key)
    pasting.input.input(.key(pasting.up))
    // Read only once this turn of the main actor is over, after the files landed.
    pasting.input.paste(pasting.key)
    pasting.input.input(.key(commandUp))
    pasting.input.pasteEnded(1, FilePaste.onClipboard)
    #expect(pasting.sent.all == [.key(command), .pasted(text, with: pasting.key), .key(pasting.up)])
  }

  @Test("a ⌘ that came up there as the device stopped holding the Mac is not put back down by a paste that waited")
  func waitedPasteLeavesUpWhatCameUp() async throws {
    let pasting = try FilePaste()
    let command = try #require(Key(code: 55, down: true, modifiers: .command))
    let commandUp = try #require(Key(code: 55, down: false, modifiers: []))
    let up = try #require(Key(code: 9, down: false, modifiers: []))
    let text = try #require(ClipboardText("newer"))
    pasting.input.hold(true)
    pasting.input.input(.key(command))
    await pasting.pasteFile()
    pasting.input.input(.key(pasting.up))
    pasting.input.paste(text, with: pasting.key)
    pasting.input.input(.key(pasting.up))
    #expect(!pasting.input.hold(false))
    pasting.input.hold(true)
    pasting.input.pasteEnded(1, FilePaste.onClipboard)
    #expect(pasting.sent.all == [.key(command), .key(commandUp), .pasted(text, with: pasting.key), .key(up)])
  }

  @Test("after a let go the next ⌘V reads afresh, so text pasted before goes again")
  func letGoRereadsText() async throws {
    let pasting = try FilePaste()
    let text = try #require(ClipboardText("copied here"))
    pasting.clipboard.copy(.text(text))
    pasting.input.paste(pasting.key)
    await eventually { pasting.sent.all.count == 1 }
    pasting.input.input(.letGo(LetGo()))
    pasting.input.paste(pasting.key)
    await eventually { pasting.sent.all.count == 3 }
    #expect(pasting.sent.all == [.pasted(text, with: pasting.key), .letGo(LetGo()), .pasted(text, with: pasting.key)])
  }

  @Test("files whose landing is heard after a let go stay read, so an unchanged ⌘V doesn't send them again")
  func landedAfterLetGoStaysRead() async throws {
    let pasting = try FilePaste()
    await pasting.pasteFile()
    pasting.input.input(.letGo(LetGo()))
    pasting.input.pasteEnded(1, FilePaste.onClipboard)
    pasting.input.paste(pasting.key)
    await eventually { pasting.sent.all.count == 2 }
    #expect(pasting.sent.all == [.letGo(LetGo()), .key(pasting.key)])
    #expect(pasting.pasted.all == [FilePaste.file])
  }

  @Test("a V whose down went comes up, though a paste of files pressed over it sent nothing")
  func heldVComesUp() async throws {
    let pasting = try FilePaste()
    let held = try #require(Key(code: 9, down: true, modifiers: []))
    pasting.input.input(.key(held))
    await pasting.pasteFile()
    pasting.input.input(.key(pasting.up))
    #expect(pasting.sent.all == [.key(held), .key(pasting.up)])
  }
}
