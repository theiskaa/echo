import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct FileOrderTests {
  // One of each message.
  private static func messages() throws -> [FileMessage] {
    let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: "a"))
    let place = try #require(WirePath(["a"]))
    let entry = try #require(FileEntry(path: place, changed: 0, item: .folder))
    let digest = try #require(FilePrefix.digest(of: .bytes(Data()), count: 0))
    return [
      .offer(offer), .fetch(try #require(FileFetch(id: 1))), .accept, .refuse(.gone), .refuse(.noRoom), .entry(entry),
      .data(try #require(FileData(Data([1])))),
      .block(try #require(FileBlock(method: .lzfse, unpacked: 100, packed: 50))),
      .packed(try #require(FilePacked(Data([1])))), .done, .landed(FileLanding(outcome: .saved, name: "a")),
      .failed(.couldntWrite), .credit(try #require(FileCredit(bytes: 1))),
      .resume(try #require(FileResume(offer: offer))),
      .held(FileHeld(item: 0, offset: 0, digest: digest)), .from(FileFrom(offset: 0)),
    ]
  }

  // The messages each place takes, by their place in ``messages()``; every other is out of turn but a refusal.
  @Test("each place takes only its own messages and a failure, and a copy taken up ends at a refusal it allows")
  func verdicts() throws {
    let copyOffer = try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: 9, name: "a"))
    let copy = try #require(FileResume(offer: copyOffer))
    let dropOffer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: "a"))
    let drop = try #require(FileResume(offer: dropOffer))
    var inBlock = FileOrder(resumed: nil)
    inBlock.took(try Self.messages()[7])
    let places: [(FileOrder, Set<Int>, [Int: FileRefusal])] = [
      (FileOrder(resumed: nil), [5, 6, 7, 9, 11], [:]),
      (inBlock, [8, 11], [:]),
      (FileOrder(resumed: drop), [11, 15], [:]),
      (FileOrder(resumed: copy), [11, 15], [3: .gone]),
    ]
    for (order, takes, refuses) in places {
      let messages = try Self.messages()
      for (index, message) in messages.enumerated() {
        let expected: FileOrder.Verdict =
          if takes.contains(index) { .takes } else if let refusal = refuses[index] { .refused(refusal) } else {
            .outOfTurn
          }
        #expect(order.verdict(on: message) == expected, "\(order.stand) \(message)")
      }
    }
  }

  @Test("where it goes on from leads a resumed transfer to receiving, a block's header into the block, whole out of it")
  func moves() throws {
    let dropOffer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: "a"))
    let drop = try #require(FileResume(offer: dropOffer))
    var order = FileOrder(resumed: drop)
    #expect(order.stand == .resuming(drop))
    order.took(.from(FileFrom(offset: 0)))
    #expect(order.stand == .receiving)
    order.took(.block(try #require(FileBlock(method: .lzfse, unpacked: 100, packed: 50))))
    #expect(order.stand == .inBlock)
    order.took(.packed(try #require(FilePacked(Data([1])))))
    #expect(order.stand == .inBlock)
    order.blockWhole()
    #expect(order.stand == .receiving)
  }
}
