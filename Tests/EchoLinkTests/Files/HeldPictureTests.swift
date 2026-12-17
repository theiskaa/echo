import EchoLink
import EchoTestSupport
import Foundation
import ImageIO
import Testing

struct HeldPictureTests {
  @Test("a picture goes on the clipboard only when it starts as a PNG does")
  func png() {
    let signature = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    #expect(HeldPicture.isPNG(signature + Data(count: 4)))
    #expect(!HeldPicture.isPNG(Data("\u{89}PNG picture".utf8)))
    #expect(!HeldPicture.isPNG(Data()))
  }

  @Test("a picture held in part opens again cut back to the bytes held, and reads back as it came")
  func reopen() throws {
    let picture = HeldPicture(expecting: 8)
    let store = picture.store
    #expect(store.reopen(["p"], 0) == nil)
    let made = try #require(store.file(["p"]))
    #expect(made.write(Data("123456".utf8)))
    #expect(store.reopen(["p"], 7) == nil)
    let again = try #require(store.reopen(["p"], 4))
    #expect(again.write(Data("x".utf8)))
    #expect(picture.bytes == Data("1234x".utf8))
    let read = try #require(store.read(["p"]))
    #expect(read.read(16) == Data("1234x".utf8))
  }

  @Test("a photo goes by its own kind's name, and a name stays as it is for bytes of no known kind")
  func named() {
    #expect(HeldPicture.name("Picture.png", for: SamplePhoto.jpeg) == "Picture.jpeg")
    #expect(HeldPicture.name("Picture.png", for: Data("not a picture".utf8)) == "Picture.png")
  }

  @Test("a photo goes on the clipboard as a PNG made of it, upright; a PNG as it came, and no picture as nothing")
  func madePNG() throws {
    let png = try #require(HeldPicture.png(from: SamplePhoto.jpeg))
    #expect(HeldPicture.isPNG(png))
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(image.width == 2)
    #expect(image.height == 1)
    #expect(HeldPicture.png(from: png) == png)
    #expect(HeldPicture.png(from: Data("not a picture".utf8)) == nil)
  }

  @Test("a picture is made a PNG only within the pixels and the PNG's bytes allowed, and none past them")
  func madeWithinLimits() throws {
    #expect(HeldPicture.png(from: SamplePhoto.jpeg, mostPixels: 2) != nil)
    #expect(HeldPicture.png(from: SamplePhoto.jpeg, mostPixels: 1) == nil)
    let made = try #require(HeldPicture.png(from: SamplePhoto.jpeg))
    #expect(HeldPicture.png(from: SamplePhoto.jpeg, mostBytes: made.count) == made)
    #expect(HeldPicture.png(from: SamplePhoto.jpeg, mostBytes: made.count - 1) == nil)
  }

  @Test("a picture of several is made a PNG of the one it shows, not the first")
  func madeOfShown() throws {
    let png = try #require(HeldPicture.png(from: SamplePhoto.burst))
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(image.width == 32)
    #expect(image.height == 48)
  }
}
