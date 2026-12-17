import AppKit
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoLink

/// A visit's input on this Mac's real clipboard, as the app gives it: a pasteboard of the test's own.
@MainActor
final class ClipboardSeamLiveTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))

  // Each test runs on its own instance: the pasteboard goes with it, even when a check fails partway.
  isolated deinit {
    pasteboard.releaseGlobally()
  }

  @Test("a paste sends what was copied here with its ⌘V as one, and input that came meanwhile after it, in order")
  func paste() async throws {
    let recorder = Recorder<InputMessage>()
    let input = VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) }
    pasteboard.clearContents()
    pasteboard.setString("copied here", forType: .string)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    let text = try #require(ClipboardText("copied here"))
    await eventually { recorder.all.count == 2 }
    let pasted = InputMessage.paste(try #require(PastedText(text, key: paste)))
    #expect(recorder.all == [pasted, .key(up)])
  }

  @Test("control beginning sends a new copy only where macOS doesn't ask")
  func arrive() throws {
    let recorder = Recorder<InputMessage>()
    let asking = VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) }
    let allowed = VisitInput(clipboard: .live(Clipboard(pasteboard) { .alwaysAllow })) { recorder.record($0) }
    pasteboard.clearContents()
    pasteboard.setString("copied here", forType: .string)
    asking.arrive()
    #expect(recorder.all.isEmpty)
    allowed.arrive()
    #expect(recorder.all == [.clipboard(try #require(ClipboardText("copied here")))])
  }

  // The names of the files a copy holds; nil when it holds no files.
  private static func names(_ copy: ClipboardCopy) -> [String]? {
    guard case .files(let files) = copy else {
      return nil
    }
    return files.map(\.lastPathComponent)
  }

  @Test("files handed out are numbered by the look that read them, and go again only by their own number")
  func filesByTheirNumber() async throws {
    let folder = URL.temporaryDirectory.appending(path: "Echo seam \(UUID())", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let seam = ClipboardSeam.live(Clipboard(pasteboard) { .ask })
    var numbers: [Int] = []
    for name in ["a.txt", "b.txt"] {
      let file = folder.appending(path: name)
      try Data(name.utf8)
        .write(to: file)
      pasteboard.clearContents()
      pasteboard.writeObjects([file as NSURL])
      let copy = try #require(await seam.copiedForPaste())
      #expect(Self.names(copy.copy) == [name])
      #expect(copy.number > (numbers.last ?? 0))
      numbers.append(copy.number)
    }
    seam.again(numbers[0])
    #expect(await seam.copiedForPaste() == nil)
    seam.again(numbers[1])
    let again = try #require(await seam.copiedForPaste())
    #expect(Self.names(again.copy) == ["b.txt"])
    #expect(again.number > numbers[1])
  }

  @Test("text read for a paste that never went is read again by its number, as files are")
  func textByItsNumber() async throws {
    let seam = ClipboardSeam.live(Clipboard(pasteboard) { .ask })
    pasteboard.clearContents()
    pasteboard.setString("copied here", forType: .string)
    let copy = try #require(await seam.copiedForPaste())
    #expect(await seam.copiedForPaste() == nil)
    seam.again(copy.number)
    let again = try #require(await seam.copiedForPaste())
    #expect(again.copy == .text(try #require(ClipboardText("copied here"))))
  }

  @Test("a look given back after the same copy was read again since leaves the newer read as it is")
  func oldLookGivenBack() async throws {
    let seam = ClipboardSeam.live(Clipboard(pasteboard) { .ask })
    pasteboard.clearContents()
    pasteboard.setString("copied here", forType: .string)
    let first = try #require(await seam.copiedForPaste())
    seam.again(first.number)
    let second = try #require(await seam.copiedForPaste())
    seam.again(first.number)
    #expect(await seam.copiedForPaste() == nil)
    seam.again(second.number)
    #expect(await seam.copiedForPaste() != nil)
  }
}
