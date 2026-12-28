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

  @Test("files an app promises, whose names it gives only once they are asked for, are called by how many they are")
  func promisedAreCounted() throws {
    for (count, name) in [(1, "1 item"), (3, "3 items")] {
      pasteboard.clearContents()
      for _ in 0..<count {
        let promise = NSFilePromiseProvider()
        promise.fileType = "public.jpeg"
        pasteboard.writeObjects([promise])
      }
      guard case .promised(let said, let promised, _) = try #require(DropReader.dropped(on: pasteboard)) else {
        Issue.record("no promise was read")
        return
      }
      #expect(said == name)
      #expect(promised == count)
    }
  }
}
