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
  // A picture `width` wide and `height` high, saved as `type`, its orientation as EXIF says it, if any.
  static func saved(as type: UTType, width: Int = 3, height: Int = 2, orientation: Int? = nil) throws -> Data {
    let context = try #require(
      CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    )
    context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let image = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil))
    let properties = orientation.map { [kCGImagePropertyOrientation: $0] as CFDictionary }
    CGImageDestinationAddImage(destination, image, properties)
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
  }

  // The width and height of a PNG; nil for anything else.
  static func size(ofPNG data: Data) -> (Int, Int)? {
    guard HeldPicture.isPNG(data), let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else {
      return nil
    }
    return (image.width, image.height)
  }

  // The shared Mac's side of a fetch of one file copied there, sent by the name `name`.
  private static func send(
    _ file: Data,
    named name: String,
    as offered: FilesOffered,
    on stream: SideStream<FileMessage>
  ) async throws -> FileEnd {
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

  // One file copied there and offered by `offered`'s name, after a let go that gave control back, fetched to a phone,
  // the Mac sending it as `sent`: how the Mac saw it end, what the phone did with it, and the cards it showed.
  private func fetchOne(
    _ data: Data,
    named offered: String,
    sentAs sent: String? = nil
  ) async throws -> (end: FileEnd, fake: FakeBringing, reports: Told<FetchReport?>) {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing(alone: .picture)
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as this returns, however it returns, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let file = try #require(
      FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: UInt64(data.count), name: offered)
    )
    fetches.letGo(since: 4)
    fetches.offer(file, from: session, writes: true, handedBack: true)
    let end = try await Self.send(data, named: sent ?? offered, as: file, on: try #require(await streams.next()))
    await reports.until { reports.last??.isOver == true }
    return (end, fake, reports)
  }

  @Test("one picture file copied there comes by itself onto a phone's clipboard as a PNG made afresh")
  func pictureFileOnClipboard() async throws {
    // A PNG with bytes after its end is made again, so only the picture goes.
    let png = try Self.saved(as: .png) + Data("trailing".utf8)
    let first = try await fetchOne(png, named: "Screenshot.png")
    #expect(first.end == .landed(FileLanding(outcome: .onClipboard, name: "Screenshot.png")))
    #expect(first.fake.copied.last?.since == 4)
    guard case .picture(let made) = first.fake.copied.last?.files else {
      Issue.record("the screenshot wasn't put on the clipboard as a picture")
      return
    }
    #expect(made != png)
    let size = Self.size(ofPNG: made)
    #expect(size?.0 == 3 && size?.1 == 2)
    // A photo saved turned on its side, as a camera saves one held upright, goes the right way up.
    let second = try await fetchOne(try Self.saved(as: .jpeg, orientation: 6), named: "IMG_0001.JPG")
    #expect(second.end == .landed(FileLanding(outcome: .onClipboard, name: "IMG_0001.JPG")))
    guard case .picture(let photo) = second.fake.copied.last?.files else {
      Issue.record("the photo wasn't put on the clipboard as a picture")
      return
    }
    let turned = Self.size(ofPNG: photo)
    #expect(turned?.0 == 2 && turned?.1 == 3)
    // Nothing was saved in a folder, nor shown.
    #expect(second.fake.events.all == ["copy", "placed"])
  }

  @Test(
    "a picture file cut short, not a picture of a kind that goes, or sent by another name never reaches the clipboard"
  )
  func pictureFileUnchecked() async throws {
    let png = try Self.saved(as: .png)
    // A picture ImageIO reads, of a kind that doesn't go, named as one that does.
    let otherKind = try Self.saved(as: try #require(UTType("public.jpeg-2000")))
    let unchecked = [
      try await fetchOne(Data("not a picture".utf8), named: "fake.jpg"),
      // Its signature and size alone, none of its pixels.
      try await fetchOne(png.prefix(33), named: "cut.png"),
      try await fetchOne(otherKind, named: "other.png"),
      try await fetchOne(png, named: "Screenshot.png", sentAs: "other.png"),
    ]
    for fetched in unchecked {
      #expect(fetched.end == .failed(.badEntry))
      #expect(fetched.fake.copied.all.isEmpty)
    }
  }

  @Test("a picture file too large to make a picture of here says so, and never reaches the clipboard")
  func pictureFileTooBig() async throws {
    let fetched = try await fetchOne(
      try Self.saved(as: .png, width: PictureFile.longestSide + 1, height: 1),
      named: "wide.png"
    )
    #expect(fetched.end == .failed(.couldntWrite))
    #expect(fetched.fake.copied.all.isEmpty)
    #expect(fetched.reports.last??.stage == .tooBig)
  }
}
