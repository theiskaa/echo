import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMobile

/// Pastes of files or a picture copied on this device that overlap: each ⌘V sends its own copy, in order, and no V;
/// a let go while an app hands a copy over drops that paste, and the next ⌘V reads the copy afresh; and what one paste
/// copied stays until its own transfer is over. Each app's hand-over and each transfer's end are held by the test
/// apart, so they can come in any order.
@Suite(.timeLimit(.minutes(1)))
@MainActor
final class StageInputPasteRaceTests {
  // A clipboard the test copies on: the types of its one item, its picture, its items, and its change count.
  private final class Board {
    var types: [[String]] = [["public.png"]]
    var picture: Data? = Data([1])
    var handed: [HandedItem] = []
    var count = 1

    func copy(picture png: Data) {
      types = [["public.png"]]
      picture = png
      handed = []
      count += 1
    }

    func copy(_ items: [HandedItem]) {
      types = items.map(\.types)
      picture = nil
      handed = items
      count += 1
    }
  }

  // Echo's own folder for what other apps hand it, made fresh for each test and removed after it.
  private let copies = URL.temporaryDirectory.appending(path: "Echo race \(UUID())", directoryHint: .isDirectory)
  private let board = Board()
  // What the hand-overs' patience is timed on.
  private let clock = ManualClock()
  // What the input sent the Mac, and each copy sent as a transfer.
  private let sent = Told<InputMessage>()
  private let pasted = Told<ClipboardCopy>()
  // Each time the transfers on their way were dropped.
  private let dropped = Told<Void>()
  // Each transfer's copy, whose `done` the test calls as the transfer is over.
  private var transfers: [PasteCopy] = []
  // A keyboard's left ⌘, by its HID usage, and the bit UIKit gives a press made with ⌘ held.
  private let leftCommand = 0xE3
  private let commandFlag = 1 << 20
  // Studio's picture paused while it was controlled, as a link going quiet leaves it: control comes back with it.
  private let paused = ViewerChromeState.studio(.controlling) { watching in
    var silent = watching
    silent.silent = true
    return .connected(silent)
  }

  isolated deinit {
    try? FileManager.default.removeItem(at: copies)
  }

  // Input controlling Studio over the board, and the visit's input under it.
  private func controlling() -> (StageInput, VisitInput) {
    let board = board
    var pasteboard = Pasteboard.empty
    pasteboard.changeCount = { board.count }
    pasteboard.items = { board.types.count }
    pasteboard.types = { board.types }
    pasteboard.picture = { board.picture }
    pasteboard.handed = { board.handed }
    let clock = clock
    let clipboard = MobileClipboard(pasteboard, copies: copies) { try await clock.sleep(for: $0) }
    let input = StageInput(clipboard: clipboard, choice: { KeyboardChoice() }, clock: ManualClock())
    let visit = VisitInput(
      clipboard: clipboard.reader(),
      pasting: { [self] copy in
        transfers.append(copy)
        pasted.record(copy.copy)
      },
      dropPastes: { [dropped] in dropped.record(()) },
      send: { [sent] in sent.record($0) }
    )
    input.begin(visit)
    input.show(.controlling)
    return (input, visit)
  }

  // A file whose app hands it over only when the test says: each hand-over asked for, with the folder it goes in.
  private func held(_ name: String, into handing: Told<HandOver>) -> HandedItem {
    HandedItem(types: ["com.adobe.pdf"], name: name, loadsPicture: false) { _, folder, _, copied in
      handing.record(HandOver(folder: folder, copied: copied))
      return {}
    }
  }

  // The app hands the file over: written where it was asked to go.
  private func handOver(_ handing: HandOver, named name: String) throws -> URL {
    let file = handing.folder.appending(path: name)
    try Data(name.utf8)
      .write(to: file)
    handing.copied(file)
    return file
  }

  private func exists(_ file: URL) -> Bool {
    FileManager.default.fileExists(atPath: file.path(percentEncoded: false))
  }

  private var downs: Int {
    Self.downs(in: sent.all)
  }

  // How many V downs with ⌘ went.
  private nonisolated static func downs(in messages: [InputMessage]) -> Int {
    messages.filter { (try? $0 == .key(KeyCode.v, true, .command)) == true }
      .count
  }

  @Test("a second picture pasted while the first goes waits for it to end, then goes as its own; neither sends a V")
  func secondPictureGoesAsItsOwn() async throws {
    let (input, visit) = controlling()
    input.paste()
    await pasted.until { [pasted] in pasted.all.count == 1 }
    board.copy(picture: Data([2]))
    input.paste()
    await settle()
    #expect(pasted.all.count == 1)
    let earlier = try #require(transfers.first)
    visit.pasteEnded(earlier.number, .landed(FileLanding(outcome: .onClipboard, name: "picture.png")))
    await pasted.until { [pasted] in pasted.all.count == 2 }
    #expect(pasted.all == [.picture(Data([1])), .picture(Data([2]))])
    #expect(downs == 0)
  }

  @Test("a picture kept through a pause is dropped, and the let go goes, once the person chose to watch meanwhile")
  func pauseThenWatch() async {
    let (input, _) = controlling()
    input.paste()
    await pasted.until { [pasted] in pasted.all.count == 1 }
    #expect(paused.controlReturns)
    input.draw(paused)
    #expect(!input.controlling)
    #expect(dropped.all.isEmpty)
    #expect(!sent.all.contains(.letGo(LetGo())))
    input.draw(.studio(.watching))
    #expect(dropped.all.count == 1)
    #expect(sent.all.contains(.letGo(LetGo())))
  }

  @Test(
    "text typed after the Mac let go of ⌘ while the device stopped holding it does not put ⌘ back down",
    arguments: [true, false]
  )
  func typedAfterMacLetGo(pictureOnItsWay: Bool) async throws {
    let (input, _) = controlling()
    _ = input.began(.test(leftCommand, commandFlag))
    if pictureOnItsWay {
      input.paste()
      await pasted.until { [pasted] in pasted.all.count == 1 }
    }
    input.draw(paused)
    // A ⌘ still held as control comes back goes down again, rightly.
    _ = input.ended(.test(leftCommand))
    input.draw(.studio(.controlling))
    let before = sent.all.count
    input.type("hello there")
    let typed = Array(sent.all.dropFirst(before))
    let text = InputMessage.text(try #require(TypedText("hello there")))
    #expect(typed == [text])
  }

  @Test(
    "Quit App with ⌘ held types Q with ⌘ after a bare Esc sent before a ⌘V of a picture, or behind one still read",
    arguments: [true, false]
  )
  func quitAfterPicture(escapesFirst: Bool) async throws {
    let (input, _) = controlling()
    let escape = {
      _ = input.began(.test(0x37, 0, MobileKeyCharacters.escape))
      _ = input.ended(.test(0x37, 0, MobileKeyCharacters.escape))
    }
    _ = input.began(.test(leftCommand, commandFlag))
    if escapesFirst {
      escape()
    }
    _ = input.began(.test(0x19, commandFlag, "v"))
    input.paste()
    if escapesFirst {
      await pasted.until { [pasted] in pasted.all.count == 1 }
    }
    _ = input.ended(.test(0x19, commandFlag, "v"))
    if !escapesFirst {
      escape()
    }
    input.run(.quitApp)
    let q = InputMessage.text(try #require(TypedText("q")))
    await sent.until { [sent] in sent.all.contains(q) }
    #expect(
      try Array(sent.all.suffix(3)) == [
        .key(KeyCode.leftCommand, false), .key(KeyCode.leftCommand, true, .command), q,
      ]
    )
  }

  @Test("Copy with ⌘ still held here after the Mac let go of it puts ⌘ down there again first")
  func copyAfterMacLetGo() throws {
    let (input, visit) = controlling()
    _ = input.began(.test(leftCommand, commandFlag))
    visit.bring()
    input.run(.copy)
    let c = InputMessage.text(try #require(TypedText("c")))
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.leftCommand, true, .command), c])
  }

  @Test(
    "Copy chosen while a picture's ⌘V is still read presses ⌘ once, and not again with ⌘ held",
    arguments: [false, true]
  )
  func copyWhilePictureRead(holds: Bool) async throws {
    let (input, _) = controlling()
    if holds {
      _ = input.began(.test(leftCommand, commandFlag))
    }
    input.pasteFromRow()
    input.run(.copy)
    let c = InputMessage.text(try #require(TypedText("c")))
    await sent.until { [sent] in sent.all.contains(c) }
    let up = try InputMessage.key(KeyCode.leftCommand, false)
    #expect(try sent.all == [.key(KeyCode.leftCommand, true, .command), c] + (holds ? [] : [up]))
  }

  @Test("a let go while an app hands a file over drops that paste; the next ⌘V reads it afresh and sends it alone")
  func letGoWhileHandedOver() async throws {
    let (input, visit) = controlling()
    let handing = Told<HandOver>()
    board.copy([held("report", into: handing)])
    input.paste()
    await handing.until { [handing] in handing.all.count == 1 }
    await clock.until(asleep: MobileClipboard.patience)
    visit.input(.letGo(LetGo()))
    input.show(.controlling)
    input.paste()
    await handing.until { [handing] in handing.all.count == 2 }
    _ = try handOver(handing.told(0), named: "report.pdf")
    let file = try handOver(handing.told(1), named: "report.pdf")
    await pasted.until { [pasted] in pasted.all.count == 1 }
    await settle()
    #expect(pasted.all == [.files([file])])
    #expect(downs == 0)
    let transfer = try #require(transfers.first)
    transfer.done()
    #expect(!exists(file))
  }

  @Test("files a paste sent stay until their own transfer is over, and a newer paste of files goes once they ended")
  func earlierFilesStay() async throws {
    let (input, visit) = controlling()
    board.copy([.written("first")])
    input.paste()
    await pasted.until { [pasted] in pasted.all.count == 1 }
    board.copy([.written("second")])
    input.paste()
    await settle()
    #expect(pasted.all.count == 1)
    let first = try #require(pasted.all.first?.files)
    let earlier = try #require(transfers.first)
    visit.pasteEnded(earlier.number, .landed(FileLanding(outcome: .onClipboard, name: "first.pdf")))
    await pasted.until { [pasted] in pasted.all.count == 2 }
    let second = try #require(pasted.all.last?.files)
    #expect(first.allSatisfy(exists))
    earlier.done()
    #expect(!first.contains(where: exists))
    #expect(second.allSatisfy(exists))
    let newer = try #require(transfers.dropFirst().first)
    newer.done()
    #expect(!second.contains(where: exists))
  }
}
