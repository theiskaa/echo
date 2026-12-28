import EchoFront
import EchoTestClock
import EchoTestSupport
import Foundation
import Testing

@testable import EchoMobile

/// Items another app lets go on the picture, copied into a folder of Echo's own as they are read, and sent as promised
/// files once they all came or the app's patience ran out.
@Suite(.timeLimit(.minutes(1)))
@MainActor
final class ItemDropTests {
  // Echo's own folder for what other apps hand it, made fresh for each test and removed after it.
  private let base = URL.temporaryDirectory.appending(path: "Echo drop \(UUID())", directoryHint: .isDirectory)
  private let clock = ManualClock()

  isolated deinit {
    try? FileManager.default.removeItem(at: base)
  }

  private var pause: @Sendable (Duration) async throws -> Void {
    { [clock] in try await clock.sleep(for: $0) }
  }

  // The drop's name, count and what its app hands over; nil when nothing was taken.
  private func handedOver(_ items: [HandedItem]) async -> (String, Int, HandedOver?)? {
    guard case .promised(let name, let count, let handOver) = ItemDrop.dropped(items, into: base, pause: pause) else {
      return nil
    }
    return (name, count, await handOver())
  }

  private func exists(_ url: URL) -> Bool {
    FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
  }

  @Test("each file dropped is copied as its first file type into a folder of its own, and all go once they came")
  func filesCopied() async throws {
    let copies = Recorder<ItemChoice>()
    let items = [HandedItem.written("report", copies: copies), .written("report", copies: copies)]
    let (name, count, handed) = try #require(await handedOver(items))
    let received = try #require(handed)
    #expect(name == "2 items")
    #expect(count == 2)
    #expect(copies.all == [.file("com.adobe.pdf"), .file("com.adobe.pdf")])
    #expect(received.files.map(\.lastPathComponent) == ["report.pdf", "report.pdf"])
    #expect(Set(received.files.map { $0.deletingLastPathComponent() }).count == 2)
    #expect(received.files.allSatisfy(exists))
    #expect(received.missed == 0)
  }

  @Test("an item whose app fails to hand it over counts as missed, and the others still go")
  func failedCountsAsMissed() async throws {
    let items = [HandedItem.written("a"), .written("b", fails: true), .written("c")]
    let (_, count, handed) = try #require(await handedOver(items))
    let received = try #require(handed)
    #expect(count == 3)
    #expect(received.files.count == 2)
    #expect(received.missed == 1)
  }

  @Test("when no item is handed over, nothing goes and the folder made for them goes too")
  func noneCame() async throws {
    let (_, _, handed) = try #require(await handedOver([.written("a", fails: true)]))
    #expect(handed == nil)
    let left = (try? FileManager.default.contentsOfDirectory(atPath: base.path(percentEncoded: false))) ?? []
    #expect(left.isEmpty)
  }

  @Test("an item still not handed over when the patience runs out counts as missed, and its copy is stopped")
  func patienceRunsOut() async throws {
    let stops = Recorder<String>()
    let items = [HandedItem.written("a"), .neverHanded("b", stops: stops)]
    guard case .promised(_, let count, let handOver) = ItemDrop.dropped(items, into: base, pause: pause) else {
      Issue.record("the drop wasn't taken")
      return
    }
    #expect(count == 2)
    // Unstructured: the hand-over waits on the clock this test moves, so it runs beside the test.
    let handed = Task { await handOver() }
    await clock.until(asleep: ItemDrop.patience)
    clock.advance(by: ItemDrop.patience)
    let received = try #require(await handed.value)
    #expect(received.files.count == 1)
    #expect(received.missed == 1)
    #expect(stops.all == ["b"])
  }

  @Test("items that all came just as the app's patience ran out are not said to have run out of it")
  func cameAsThePatienceRanOut() async throws {
    let handing = try #require(try ItemHandOver.start([.written("a")], in: base))
    // A patience that ends without a word of its cancelling, as a sleep that finished just as it was cancelled does.
    let never = AsyncStream<Void> { _ in }
    let received = await handing.received(within: ItemDrop.patience) { _ in
      for await _ in never {}
    }
    #expect(!received.ranOut)
  }

  @Test("files handed over out of order go in the order they were chosen, so their names are given in that order")
  func selectionOrder() async throws {
    let handing = Told<HandedItem.Copied>()
    let item = HandedItem(types: ["com.adobe.pdf"], name: "report", loadsPicture: false) { _, folder, name, copied in
      handing.record { url in
        copied(url ?? folder.appending(path: name ?? "report.pdf"))
      }
      return {}
    }
    guard case .promised(_, _, let handOver) = ItemDrop.dropped([item, item], into: base, pause: pause) else {
      Issue.record("the drop wasn't taken")
      return
    }
    let handed = Task { await handOver() }
    await handing.until { [handing] in handing.all.count == 2 }
    let order = handing.all.enumerated()
    for (index, copied) in order.reversed() {
      let folder = try #require(
        FileManager.default.subpathsOfDirectory(atPath: base.path(percentEncoded: false))
          .first { $0.hasSuffix("/\(index)") }
      )
      let file = base.appending(path: folder)
        .appending(path: "report.pdf")
      try Data([UInt8(index)])
        .write(to: file)
      copied(file)
    }
    let received = try #require(await handed.value)
    #expect(received.files.map { $0.deletingLastPathComponent().lastPathComponent } == ["0", "1"])
  }

  @Test("a drop Echo can't make a folder for is taken and fails, rather than going unsaid")
  func noFolderFails() async throws {
    try Data()
      .write(to: base)
    guard case .promised(_, let count, let handOver) = ItemDrop.dropped([.written("a")], into: base, pause: pause)
    else {
      Issue.record("the drop wasn't taken")
      return
    }
    #expect(count == 1)
    #expect(await handOver() == nil)
  }

  @Test("a drag of only links and text is nothing Echo takes, and no folder is made for it")
  func nothingTaken() {
    #expect(!ItemDrop.takes([.link]))
    #expect(ItemDrop.takes([.link, .written("a")]))
    #expect(ItemDrop.dropped([.link], into: base, pause: pause) == nil)
    #expect(!exists(base))
  }

  @Test("the drop is named by the first item Echo takes, past a link before it")
  func namedByFirstTaken() async throws {
    let (name, count, _) = try #require(await handedOver([.link, .written("Notes", types: ["public.plain-text"])]))
    #expect(name == "Notes.txt")
    #expect(count == 1)
  }

  @Test("items are called by the first one's name alone, and by how many they are where it has none or there are more")
  func saidByNameOrCount() {
    let unnamed = HandedItem(types: ["com.adobe.pdf"], name: nil, loadsPicture: false) { _, _, _, _ in {} }
    let sets = [[HandedItem.written("Notes")], [unnamed], [.written("Notes"), unnamed]]
    #expect(sets.map { ItemHandOver.described($0)?.name } == ["Notes.pdf", "1 item", "2 items"])
  }
}
