import EchoFront
import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMobile

extension StageFilesTests {
  // Drops a file on the picture `stage` shows, which the Mac turns away as it is locked, until the card offers to send
  // it again.
  private func refused(
    on stage: StageController,
    _ stream: () async -> SideStream<FileMessage>?
  ) async throws {
    let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)-Notes.txt")
    try Data("notes".utf8)
      .write(to: file)
    stage.visit.files?.drop(x: 10, y: 10) { .files([file]) }
    let stream = try #require(await stream())
    guard case .offer = try await stream.next() else {
      Issue.record("no offer came")
      return
    }
    try await stream.send(.refuse(.locked))
    await stream.end()
    await eventually { stage.visit.shown?.chrome.transfer?.action == "Send Again" }
  }

  @Test("a file the Mac refused stays on the card until the person sends it again, and then goes, though they watch")
  func sendAgain() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await controlled(on: link, by: host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    try await refused(on: stage) { await streams.next(isolation: #isolation) }
    #expect(stage.visit.shown?.chrome.transferAction == .sendAgain)
    #expect(stage.visit.shown?.chrome.transfer?.detail == "Studio was locked")
    // An end that offers nothing goes a moment after it was read; this one waits.
    #expect(!clock.sleeps(until: clock.now.advanced(by: Visit.passingNote)))
    stage.visit.send(.watch)
    stage.visit.send(.sendAgain)
    let again = try #require(await streams.next())
    guard case .offer = try await again.next() else {
      Issue.record("no offer came")
      return
    }
    #expect(stage.pane.input.controlling)
    await again.end()
    stage.visit.disconnect()
  }

  @Test("a file sent again while the picture is paused waits for the connection, or stays on its card while watching")
  func sendAgainPaused() async throws {
    for watching in [false, true] {
      let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
      defer { close() }
      let stage = try await controlled(on: link, by: host)
      var streams = host.fileStreams()
        .makeAsyncIterator()
      try await refused(on: stage) { await streams.next(isolation: #isolation) }
      if watching {
        stage.visit.send(.watch)
      }
      close()
      await eventually { stage.visit.shown?.chrome.dimmed == true }
      stage.visit.send(.sendAgain)
      #expect((stage.visit.files?.transfers.failed != nil) == watching)
      #expect((stage.visit.files?.transfer?.sendsAgain == true) == watching)
      stage.visit.disconnect()
    }
  }

  @Test("files copied on the Mac show over a file that failed, which comes back once they are put away")
  func copiedOverFailed() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await controlled(on: link, by: host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    try await refused(on: stage) { await streams.next(isolation: #isolation) }
    // What the Mac copies is offered here only once it was let go.
    stage.pane.input.keyChanged(true, inFront: false, for: stage)
    let bytes = BringRule.most + 1
    let offered = try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: bytes, name: "movie.mov"))
    try await host.control.send(.filesOffered(offered))
    await eventually { stage.visit.shown?.chrome.transfer?.action == "Bring" }
    stage.visit.send(.cancelTransfer)
    await eventually { stage.visit.shown?.chrome.transfer?.action == "Send Again" }
    stage.visit.disconnect()
  }

  @Test("the ✕ on a file that failed puts its card away and sends nothing")
  func failedPutAway() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await controlled(on: link, by: host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    try await refused(on: stage) { await streams.next(isolation: #isolation) }
    stage.visit.send(.cancelTransfer)
    #expect(stage.visit.shown?.chrome.transfer == nil)
    #expect(stage.visit.files?.transfers.takeFailed() == nil)
    stage.visit.disconnect()
  }
}
