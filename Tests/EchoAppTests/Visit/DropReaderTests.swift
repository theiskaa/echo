import AppKit
import Testing

@testable import EchoApp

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

  @Test("every file promised is waited for, as an older app's promise may hand over several")
  func severalPerPromise() async {
    let (results, result) = AsyncStream<URL?>.makeStream()
    let names = ["a.jpg", "b.jpg", "c.jpg"]
    for name in names {
      result.yield(URL(filePath: "/promised/\(name)"))
    }
    let gathered = await DropReader.gather(results) { names.count }
    #expect(gathered.files.map(\.lastPathComponent) == names)
    #expect(gathered.missed == 0)
  }

  @Test("files an app fails to hand over, or never hands over in time, are counted as missed")
  func missed() async {
    let (results, result) = AsyncStream<URL?>.makeStream()
    result.yield(URL(filePath: "/promised/a.jpg"))
    result.yield(nil)
    result.finish()
    let gathered = await DropReader.gather(results) { 3 }
    #expect(gathered.files.count == 1)
    #expect(gathered.missed == 2)
  }
}
