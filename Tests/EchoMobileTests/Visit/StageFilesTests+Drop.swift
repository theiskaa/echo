import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMobile

/// Files another app drags over the stage's picture and lets go there, through a whole visit to a Mac played on the
/// other end of a link in memory: taken only while the person controls the Mac, as on a Mac.
extension StageFilesTests {
  @Test(
    "files dragged over a picture only watched light no edge, say to take control, and a drop there copies nothing",
    .enabled(if: Frame.pictureDecodes)
  )
  func dropWhileWatching() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await controlled(on: link, by: host)
    stage.visit.send(.watch)
    await eventually { !stage.pane.input.controlling }
    #expect(!stage.pane.events.dragging(true))
    #expect(stage.visit.shown?.chrome.dropping == false)
    #expect(stage.visit.shown?.chrome.note == ViewerWords.takeControlToDrop)
    let copies = Recorder<ItemChoice>()
    stage.pane.events.dropped(10, 20, [.written("report", copies: copies)])
    #expect(copies.all.isEmpty)
    #expect(stage.visit.shown?.chrome.note == nil)
    #expect(stage.visit.shown?.chrome.transfer == nil)
    stage.visit.disconnect()
  }

  @Test(
    "files over a picture being controlled light its edge, and let go they go to the Mac where they were let go",
    .enabled(if: Frame.pictureDecodes)
  )
  func dropWhileControlling() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let copies = URL.temporaryDirectory.appending(path: "Echo drop \(UUID())", directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: copies) }
    let stage = try await controlled(on: link, by: host, copies: copies)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    #expect(stage.pane.events.dragging(true))
    #expect(stage.visit.shown?.chrome.dropping == true)
    #expect(stage.visit.shown?.chrome.note == ViewerWords.dropHere("Studio"))
    stage.pane.events.dropped(1000, 2000, [.written("report")])
    #expect(stage.visit.shown?.chrome.dropping == false)
    let stream = try #require(await streams.next())
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("no offer came")
      return
    }
    #expect(offer.purpose == .dropped)
    #expect(offer.x == 1000)
    #expect(offer.y == 2000)
    #expect(offer.name == "report.pdf")
    stage.visit.disconnect()
  }
}
