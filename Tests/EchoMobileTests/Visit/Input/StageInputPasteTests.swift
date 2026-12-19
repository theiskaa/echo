import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMobile

/// A picture or files copied on this device and pasted on the Mac with ⌘V: read inside the paste and sent as a transfer
/// as a Mac sends its own, which the Mac pastes itself, so the V goes nowhere, neither down nor up.
@Suite(.timeLimit(.minutes(1)))
@MainActor
final class StageInputPasteTests {
  private let png = Data([0x89, 0x50, 0x4E, 0x47])
  // Echo's own folder for what other apps hand it, made fresh for each test and removed after it.
  private let copies = URL.temporaryDirectory.appending(path: "Echo paste \(UUID())", directoryHint: .isDirectory)
  // What the input sent the Mac, and each copy it sent as a transfer.
  private let sent = Told<InputMessage>()
  private let pasted = Told<ClipboardCopy>()
  // The visit's input the stage sends through, which the test tells how each transfer ended.
  private var visit: VisitInput?

  isolated deinit {
    try? FileManager.default.removeItem(at: copies)
  }

  // Input controlling Studio over `pasteboard`, whose transfers end as the test lands them.
  private func controlling(_ pasteboard: Pasteboard) -> StageInput {
    let clipboard = MobileClipboard(pasteboard, copies: copies)
    let input = StageInput(clipboard: clipboard, choice: { KeyboardChoice() }, clock: ManualClock())
    let (pasted, sent) = (pasted, sent)
    let visit = VisitInput(
      clipboard: clipboard.reader(),
      pasting: { copy in pasted.record(copy.copy) },
      send: { sent.record($0) }
    )
    self.visit = visit
    input.begin(visit)
    input.show(.controlling)
    return input
  }

  // A clipboard holding one copy of the types given, whose picture is `png` and whose items are `handed`.
  private func copied(_ types: [String], handed: [HandedItem] = []) -> Pasteboard {
    let png = png
    return Pasteboard(
      changeCount: { 1 },
      isPrivate: { false },
      hasText: { false },
      items: { 1 },
      text: { nil },
      put: { _ in },
      hasPicture: { true },
      putPicture: { _ in false },
      types: { [types] },
      picture: { png },
      handed: { handed }
    )
  }

  @Test("a ⌘V of a picture copied here sends it once, and no V; a ⌘V after it pastes what the Mac holds")
  func pictureSendsNoV() async throws {
    let input = controlling(copied(["public.png"]))
    let before = sent.all.count
    input.paste()
    await pasted.until { [pasted] in pasted.all.count == 1 }
    #expect(pasted.all == [.picture(png)])
    input.tapRow(.escape)
    await sent.until { [sent] in sent.all.count > before }
    #expect(try !sent.all.contains(.key(KeyCode.v, true, .command)))
    #expect(try !sent.all.contains(.key(KeyCode.v, false)))
    let typed = sent.all.count
    input.paste()
    await sent.until { [sent] in sent.all.count == typed + 2 }
    #expect(try Array(sent.all.dropFirst(typed)) == [.key(KeyCode.v, true, .command), .key(KeyCode.v, false)])
    #expect(pasted.all.count == 1)
  }

  @Test("a ⌘V of files copied here waits while their app hands them over, then sends them, and no V")
  func filesSendNoV() async throws {
    let handing = Told<HandedItem.Copied>()
    let file = HandedItem(types: ["com.adobe.pdf"], name: "report", loadsPicture: false) { _, _, _, copied in
      handing.record(copied)
      return {}
    }
    let input = controlling(copied(["com.adobe.pdf"], handed: [file]))
    let before = sent.all.count
    input.paste()
    await handing.until { [handing] in handing.all.count == 1 }
    #expect(pasted.all.isEmpty)
    try FileManager.default.createDirectory(at: copies, withIntermediateDirectories: true)
    let report = copies.appending(path: "report.pdf")
    try Data("report".utf8)
      .write(to: report)
    handing.all.first?(report)
    await pasted.until { [pasted] in pasted.all.count == 1 }
    #expect(pasted.all == [.files([report])])
    input.tapRow(.escape)
    await sent.until { [sent] in sent.all.count > before }
    #expect(try !sent.all.contains(.key(KeyCode.v, true, .command)))
  }

  @Test("a ⌘V whose picture didn't paste on the Mac sends it again with the next ⌘V")
  func missedGoesAgain() async throws {
    let input = controlling(copied(["public.png"]))
    input.paste()
    await pasted.until { [pasted] in pasted.all.count == 1 }
    visit?.pasteEnded(1, .failed(.couldntWrite))
    input.paste()
    await pasted.until { [pasted] in pasted.all.count == 2 }
    #expect(try !sent.all.contains(.key(KeyCode.v, true, .command)))
  }
}
