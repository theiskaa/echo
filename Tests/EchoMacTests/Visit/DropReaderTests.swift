import AppKit
import Testing

@testable import EchoMac

@MainActor
final class DropReaderTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))

  // Each test runs on its own instance: the pasteboard goes with it, even when a check fails partway.
  isolated deinit {
    pasteboard.releaseGlobally()
  }

  @Test("files let go are read as the files themselves")
  func files() {
    let file = URL(filePath: "/tmp/a.pdf")
    pasteboard.clearContents()
    pasteboard.writeObjects([file as NSURL])
    guard case .files(let files) = DropReader.dropped(on: pasteboard) else {
      Issue.record("no files were read")
      return
    }
    #expect(files == [file])
  }

  @Test("a drag with neither files nor promises is read as nothing")
  func nothing() {
    pasteboard.clearContents()
    pasteboard.setString("words", forType: .string)
    #expect(DropReader.dropped(on: pasteboard) == nil)
  }
}
