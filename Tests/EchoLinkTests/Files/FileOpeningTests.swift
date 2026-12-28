import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

// What a receiver's first answer comes to, for a fresh offer and for a resume of a drop and of a copy.
struct FileOpeningTests {
  private static let tree = FileTree(["/d": .folder, "/d/a": .file(Data("abc".utf8), runs: false)])
  private static let walk = FileWalk([URL(filePath: "/d/a")], source: tree.source)

  @Test("an offer goes once taken, and ends or fails on every other answer as it always has")
  func offer() throws {
    let opening = FileSending.Opening.offer(
      try #require(FileOffer(purpose: .dropped, items: 1, bytes: 3, name: "a"))
    )
    let landing = FileLanding(outcome: .saved, name: "a")
    let cases: [(FileSending.Heard, FileSending.Opening.Answered)] = [
      (.reply(.message(.accept)), .goes(nil)),
      (.reply(.message(.refuse(.noRoom))), .ends(.refused(.noRoom))),
      (.reply(.message(.refuse(.gone))), .fails(.badEntry)),
      (.reply(.message(.failed(.couldntWrite))), .ends(.failed(.couldntWrite))),
      (.reply(.message(.landed(landing))), .fails(.badEntry)),
      (.reply(.ended), .ends(.dropped)),
      (.reply(.unreadable(.garbled)), .ends(.dropped)),
      (.quiet(0), .ends(.dropped)),
      (.cancelled, .ends(.failed(.cancelled))),
    ]
    for (heard, expected) in cases {
      #expect(opening.answered(heard, in: Self.walk) == expected)
    }
  }

  @Test("a resume goes on from a place the walk has, and the shared mac's answers end it only as its way allows")
  func resume() throws {
    let digest = try #require(FilePrefix.digest(of: .bytes(Data()), count: 0))
    let dropOffer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 3, name: "a"))
    let drop = FileSending.Opening.resume(try #require(FileResume(offer: dropOffer)))
    let copyOffer = try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: 3, name: "a"))
    let copy = FileSending.Opening.resume(try #require(FileResume(offer: copyOffer)))
    let landing = FileLanding(outcome: .saved, name: "a")
    let held = FileHeld(item: 0, offset: 0, digest: digest)
    let start = try #require(FileMaking.Start(held, in: Self.walk))
    let cases: [(FileSending.Opening, FileSending.Heard, FileSending.Opening.Answered)] = [
      (drop, .reply(.message(.held(held))), .goes(start)),
      (drop, .reply(.message(.held(FileHeld(item: 2, offset: 0, digest: digest)))), .fails(.badEntry)),
      (drop, .reply(.message(.landed(landing))), .ends(.landed(landing))),
      (drop, .reply(.message(.refuse(.noRoom))), .ends(.refused(.noRoom))),
      (drop, .reply(.message(.refuse(.tooManyItems))), .fails(.badEntry)),
      (drop, .reply(.message(.accept)), .fails(.badEntry)),
      (drop, .reply(.ended), .ends(.dropped)),
      (drop, .quiet(0), .ends(.dropped)),
      (drop, .cancelled, .ends(.failed(.cancelled))),
      (copy, .reply(.message(.held(held))), .goes(start)),
      (copy, .reply(.message(.landed(landing))), .fails(.badEntry)),
      (copy, .reply(.message(.refuse(.gone))), .fails(.badEntry)),
      (copy, .reply(.message(.failed(.cancelled))), .ends(.failed(.cancelled))),
    ]
    for (opening, heard, expected) in cases {
      #expect(opening.answered(heard, in: Self.walk) == expected)
    }
  }

  @Test("a resume waits as long as the receiver waits for one still under way, then the quiet limit and the read back")
  func limits() throws {
    let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 1_000_000_000, name: "a"))
    #expect(FileSending.Opening.offer(offer).limit == FileSending.quietLimit)
    let resume = FileSending.Opening.resume(try #require(FileResume(offer: offer)))
    #expect(resume.limit == ComeBack.tries + FileSending.quietLimit + .seconds(10))
  }
}
