import EchoLink
import EchoTestClock
import EchoWire
import Foundation
import Testing

extension SideStream<FileMessage> {
  /// The next request for offered files, failing the calling test on any other message.
  package func nextFetch(sourceLocation: SourceLocation = #_sourceLocation) async throws -> FileFetch {
    let message = try await next()
    let fetch: FileFetch? = if case .fetch(let value) = message { value } else { nil }
    return try #require(fetch, "Expected a file request", sourceLocation: sourceLocation)
  }

  /// File pieces of the requested size, with no delay or quiet timeout.
  package static func unpaced(piece: Int = FileData.longest) -> FileSending.Pace {
    FileSending.Pace(
      piece: { piece },
      sent: { _ in 0 },
      wait: { _ in },
      now: { .zero },
      quiet: ManualClock.never
    )
  }

  /// Files copied on the other Mac, as it offers them: number `id`, every item at every depth counted.
  ///
  /// - Parameters:
  ///   - id: Which offer.
  ///   - files: The items copied there.
  ///   - source: Where they are read.
  /// - Returns: The offer.
  /// - Throws: When the offer can't be made.
  public static func offered(_ id: UInt32, files: [URL], from source: FileSource) throws -> FilesOffered {
    let walk = FileWalk(files, source: source)
    return try #require(
      FilesOffered(
        id: id,
        purpose: .pastedFiles,
        items: UInt32(walk.items.count),
        bytes: walk.bytes,
        name: walk.roots.first ?? ""
      )
    )
  }

  /// The other Mac's side of a fetch of what it offered: reads the fetch, then sends the items as any sender does, at
  /// once, and says how the fetch ended.
  ///
  /// - Parameters:
  ///   - files: The items copied there.
  ///   - source: Where they are read.
  ///   - offered: What was offered of them.
  /// - Returns: How it ended; dropped when the fetch asked for was another.
  /// - Throws: When the offer can't be made.
  public func sendFiles(_ files: [URL], from source: FileSource, as offered: FilesOffered) async throws -> FileEnd {
    guard case .fetch(let fetch) = try await next(), fetch.id == offered.id else {
      return .dropped
    }
    let offer = try #require(
      FileOffer(purpose: offered.purpose, items: offered.items, bytes: offered.bytes, name: offered.name)
    )
    let end = await FileSending.send(
      FileWalk(files, source: source),
      opening: .offer(offer),
      on: self,
      source: source,
      pace: Self.unpaced(),
      cancelling: { _ in },
      lingering: { try? await ManualClock.never(.seconds(1)) },
      progress: { _ in }
    )
    await self.end()
    return end
  }
}
