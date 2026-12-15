import EchoLink
import EchoTestClock
import EchoWire
import Foundation
import Testing

extension SideStream<FileMessage> {
  /// A picture copied on the other Mac, as it offers it: number `id`.
  ///
  /// - Parameters:
  ///   - id: Which offer.
  ///   - png: The picture.
  /// - Returns: The offer.
  /// - Throws: When the offer can't be made.
  public static func offered(_ id: UInt32, picture png: Data) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedPicture, items: 1, bytes: UInt64(png.count), name: "Picture.png"))
  }

  /// The other Mac's side of a fetch of a picture it offered: reads the fetch, then sends the picture as any sender
  /// does, and says how the fetch ended.
  ///
  /// - Parameters:
  ///   - png: The picture.
  ///   - offered: What was offered of it.
  /// - Returns: How it ended; dropped when the fetch asked for was another.
  /// - Throws: When the offer can't be made.
  public func sendPicture(_ png: Data, as offered: FilesOffered) async throws -> FileEnd {
    guard case .fetch(let fetch) = try await next(), fetch.id == offered.id else {
      return .dropped
    }
    let url = URL(filePath: "/Picture.png")
    let source = FileSource.bytes(png, at: url)
    let offer = try #require(
      FileOffer(purpose: offered.purpose, items: offered.items, bytes: offered.bytes, name: offered.name)
    )
    let pace = FileSending.Pace(
      piece: { FileData.longest },
      sent: { _ in 0 },
      wait: { _ in },
      now: { .zero },
      quiet: ManualClock.never
    )
    let end = await FileSending.send(
      FileWalk([url], source: source),
      as: offer,
      on: self,
      source: source,
      pace: pace,
      cancelling: { _ in },
      lingering: { try? await ManualClock.never(.seconds(1)) },
      progress: { _ in }
    )
    await self.end()
    return end
  }
}
