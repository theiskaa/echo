import CoreGraphics
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@testable import EchoViewer

// One picture file copied in Finder there, coming to a device that keeps files in a folder of its own.
extension FetchesTests {
  // A picture 3 wide and 2 high, saved as `type`, its orientation as EXIF says it, if any.
  private static func saved(as type: UTType, orientation: Int? = nil) throws -> Data {
    let context = try #require(
      CGContext(
        data: nil,
        width: 3,
        height: 2,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    )
    context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: 3, height: 2))
    let image = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil))
    let properties = orientation.map { [kCGImagePropertyOrientation: $0] as CFDictionary }
    CGImageDestinationAddImage(destination, image, properties)
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
  }

  // The width and height of a PNG; nil for anything else.
  private static func size(ofPNG data: Data) -> (Int, Int)? {
    guard HeldPicture.isPNG(data), let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else {
      return nil
    }
    return (image.width, image.height)
  }

  // The shared Mac's side of a fetch of one file copied there, named `name`.
  private static func send(
    _ file: Data,
    named name: String,
    as offered: FilesOffered,
    on stream: SideStream<FileMessage>
  )
    async throws -> FileEnd
  {
    guard case .fetch(let fetch) = try await stream.next(), fetch.id == offered.id else {
      return .dropped
    }
    let url = URL(filePath: "/\(name)")
    let source = FileSource.bytes(file, at: url)
    let offer = try #require(
      FileOffer(purpose: offered.purpose, items: offered.items, bytes: offered.bytes, name: offered.name)
    )
    let end = await FileSending.send(
      FileWalk([url], source: source),
      as: offer,
      on: stream,
      source: source,
      pace: wide,
      cancelling: { _ in },
      lingering: never,
      progress: { _ in }
    )
    await stream.end()
    return end
  }

  private static func file(_ data: Data, named name: String) throws -> FilesOffered {
    try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: UInt64(data.count), name: name))
  }

  @Test("one picture file copied there comes by itself onto a phone's clipboard: a PNG as it is, a photo made one")
  func pictureFileOnClipboard() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing(alone: .picture)
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    let serving = Task { await fetches.serve(viewer, as: session) }
    let png = try Self.saved(as: .png)
    let screenshot = try Self.file(png, named: "Screenshot.png")
    fetches.letGo(since: 4)
    fetches.offer(screenshot, from: session, writes: true)
    let first = try await Self.send(
      png,
      named: "Screenshot.png",
      as: screenshot,
      on: try #require(await streams.next())
    )
    #expect(first == .landed(FileLanding(outcome: .onClipboard, name: "Screenshot.png")))
    #expect(fake.copied.last?.files == .picture(png))
    #expect(fake.copied.last?.since == 4)
    // A photo saved turned on its side, as a camera saves one held upright, goes the right way up.
    let jpeg = try Self.saved(as: .jpeg, orientation: 6)
    let photo = try #require(
      FilesOffered(id: 2, purpose: .pastedFiles, items: 1, bytes: UInt64(jpeg.count), name: "IMG_0001.JPG")
    )
    fetches.letGo(since: 5)
    fetches.offer(photo, from: session, writes: true)
    let second = try await Self.send(jpeg, named: "IMG_0001.JPG", as: photo, on: try #require(await streams.next()))
    #expect(second == .landed(FileLanding(outcome: .onClipboard, name: "IMG_0001.JPG")))
    guard case .picture(let made) = fake.copied.last?.files else {
      Issue.record("the photo wasn't put on the clipboard as a picture")
      return
    }
    let size = Self.size(ofPNG: made)
    #expect(size?.0 == 2 && size?.1 == 3)
    // Nothing was saved in a folder, nor shown.
    #expect(fake.events.all == ["copy", "placed", "copy", "placed"])
    close()
    serving.cancel()
    await serving.value
  }

  @Test("a picture file that turns out not to be one is never put on the clipboard")
  func pictureFileUnreadable() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing(alone: .picture)
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    let serving = Task { await fetches.serve(viewer, as: session) }
    let bytes = Data("not a picture".utf8)
    let offered = try Self.file(bytes, named: "fake.jpg")
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let end = try await Self.send(bytes, named: "fake.jpg", as: offered, on: try #require(await streams.next()))
    #expect(end == .failed(.badEntry))
    #expect(fake.copied.all.isEmpty)
    close()
    serving.cancel()
    await serving.value
  }
}
