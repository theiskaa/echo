import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// A fresh clipboard and the input's record of pastes, their transfers and the messages that went to the Mac.
@MainActor
struct FilePaste {
  static let onClipboard = FileEnd.landed(FileLanding(outcome: .onClipboard, name: "a.pdf"))
  static let file = ClipboardCopy.files([URL(filePath: "/tmp/a.pdf")])

  let clipboard = FakeClipboard()
  let input: VisitInput
  let sent = Recorder<InputMessage>()
  let pasted = Recorder<ClipboardCopy>()
  let dropped = Recorder<Void>()
  let key: Key
  let up: Key

  init() throws {
    key = try #require(Key(code: 9, down: true, modifiers: .command))
    up = try #require(Key(code: 9, down: false, modifiers: .command))
    let (sent, pasted, dropped) = (sent, pasted, dropped)
    input = VisitInput(
      clipboard: clipboard.seam,
      pasting: { copy in pasted.record(copy.copy) },
      dropPastes: { dropped.record(()) },
      send: { sent.record($0) }
    )
  }

  func pasteFile() async {
    clipboard.copy(Self.file)
    input.paste(key)
    await eventually { pasted.all.count == 1 }
  }
}
