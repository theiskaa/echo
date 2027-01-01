import CoreGraphics
import CoreVideo
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

struct DrawnPictureTests {
  @Test("handing over the picture last drawn converts nothing, says its generation and counts each picture drawn")
  func handsOverAsHeld() throws {
    let drawn = DrawnPicture()
    #expect(drawn.last().count == 0)
    #expect(drawn.last().picture == nil)
    let first = try Self.picture()
    let second = try Self.picture()
    drawn.drew(first, PictureTag(generation: 1, frame: 1, qp: 22))
    #expect(drawn.last().picture === first)
    #expect(drawn.last().count == 1)
    drawn.drew(second, PictureTag(generation: 1, frame: 1, qp: 22))
    drawn.drew(second, PictureTag(generation: 2, frame: 1, qp: 22))
    let last = drawn.last()
    #expect(last.picture === second)
    #expect(last.image == nil)
    #expect(last.generation == 2)
    #expect(last.count == 3)
  }

  @Test("a picture that lands after a newer one of its generation is not kept, and one of a new generation is")
  func olderLandingNotKept() throws {
    let drawn = DrawnPicture()
    let older = try Self.picture()
    let newer = try Self.picture()
    drawn.drew(newer, PictureTag(generation: 1, frame: 2, qp: 22))
    drawn.drew(older, PictureTag(generation: 1, frame: 1, qp: 22))
    #expect(drawn.last().picture === newer)
    #expect(drawn.last().count == 1)
    drawn.drew(older, PictureTag(generation: 2, frame: 1, qp: 22))
    #expect(drawn.last().picture === older)
  }

  @Test("a picture of a generation before one already drawn lands late and is not kept, so no still is made of it")
  func olderGenerationNotKept() throws {
    let drawn = DrawnPicture()
    let before = try Self.picture()
    let after = try Self.picture()
    drawn.drew(after, PictureTag(generation: 2, frame: 1, qp: 22))
    drawn.drew(before, PictureTag(generation: 1, frame: 7, qp: 22))
    #expect(drawn.last().picture === after)
    #expect(drawn.last().generation == 2)
  }

  @Test("a new session's frames are kept though the session before drew later frames of the same generation")
  func newSessionNumbersAfresh() throws {
    let drawn = DrawnPicture()
    let before = try Self.picture()
    let after = try Self.picture()
    drawn.drew(before, PictureTag(generation: 1, frame: 500, qp: 22))
    drawn.newSession()
    #expect(drawn.last().picture === before)
    drawn.drew(after, PictureTag(generation: 1, frame: 1, qp: 22))
    #expect(drawn.last().picture === after)
  }

  @Test("letting go of the picture keeps the count, so a picture drawn after is never taken for one seen before")
  func countOutlivesForgetting() throws {
    let drawn = DrawnPicture()
    drawn.drew(try Self.picture(), PictureTag(generation: 1, frame: 1, qp: 22))
    drawn.drew(try Self.picture(), PictureTag(generation: 1, frame: 1, qp: 22))
    drawn.forget()
    #expect(drawn.last().picture == nil)
    #expect(drawn.last().generation == nil)
    #expect(drawn.last().count == 2)
    drawn.drew(try Self.picture(), PictureTag(generation: 2, frame: 1, qp: 22))
    #expect(drawn.last().count == 3)
  }

  @Test("a frame drawn again counts once, so its second draw never takes a sharp still's place")
  @MainActor
  func redrawCountsOnce() async throws {
    let drawn = DrawnPicture()
    let told = Recorder<String>()
    drawn.await(2, bar: StillSwap.detailed) {
      told.record("first")
    } drawn: { fades in
      told.record(fades ? "shown" : "cut")
    }
    let key = PictureTag(generation: 2, frame: 1, qp: 44, isKey: true)
    let picture = try Self.picture()
    for _ in 0..<3 {
      drawn.drew(picture, key)
    }
    await eventually { told.all == ["first"] }
    drawn.drew(picture, PictureTag(generation: 2, frame: 2, qp: 22, isSharpening: true))
    await eventually { told.all == ["first", "shown"] }
  }

  @Test("pictures of a generation other than the one awaited never tell its wait anything")
  @MainActor
  func otherGenerationTellsNothing() async throws {
    let drawn = DrawnPicture()
    let told = Recorder<String>()
    drawn.await(2, bar: nil) {
      told.record("first")
    } drawn: { fades in
      told.record(fades ? "shown" : "cut")
    }
    drawn.drew(try Self.picture(), PictureTag(generation: 1, frame: 9, qp: 22))
    drawn.drew(try Self.picture(), PictureTag(generation: 2, frame: 1, qp: 44, isKey: true))
    await eventually { told.all == ["shown"] }
  }

  @Test("a picture that changes what shows takes a sharp still's place at once, unfaded, as the wait's end the first")
  @MainActor
  func changeShowsAtOnce() async throws {
    let drawn = DrawnPicture()
    let told = Recorder<String>()
    drawn.await(2, bar: StillSwap.detailed) {
      told.record("first")
    } drawn: { fades in
      told.record(fades ? "shown" : "cut")
    }
    drawn.drew(try Self.picture(), PictureTag(generation: 2, frame: 1, qp: 44, isKey: true))
    drawn.drew(try Self.picture(), PictureTag(generation: 2, frame: 2, qp: 40))
    await eventually { told.all == ["first", "cut"] }
    #expect(drawn.enough(2) == nil)
  }

  @Test("no still is made of a picture of the awaited generation that never showed: a quick turn back keeps the last")
  func noStillOfHidden() async throws {
    let drawn = DrawnPicture(tell: { _ in })
    drawn.drew(try Self.picture(), PictureTag(generation: 1, frame: 1, qp: 18))
    drawn.await(2, bar: StillSwap.detailed) {
    } drawn: { _ in
    }
    drawn.drew(try Self.picture(), PictureTag(generation: 2, frame: 1, qp: 44, isKey: true))
    #expect(drawn.hides)
    #expect(await drawn.still() == nil)
    #expect(await drawn.still(hidden: true)?.showed == false)
    drawn.drew(try Self.picture(), PictureTag(generation: 2, frame: 2, qp: 22, isSharpening: true))
    let still = try #require(await drawn.still())
    #expect(still.generation == 2)
    #expect(still.qp == 22)
  }

  @Test("all of the display counts as drawn only once its generation's first picture is, and not in the session after")
  func drawsWhole() throws {
    let drawn = DrawnPicture(tell: { _ in })
    var parts = PictureParts()
    #expect(!drawn.drawsWhole(parts.last))
    parts.started(StreamStarted(generation: 2, display: 1, width: 64, height: 40), session: drawn.session)
    drawn.await(2, bar: nil) {
    } drawn: { _ in
    }
    #expect(!drawn.drawsWhole(parts.last))
    drawn.drew(try Self.picture(), PictureTag(generation: 2, frame: 1, qp: 22, isKey: true))
    #expect(drawn.drawsWhole(parts.last))
    drawn.newSession()
    #expect(!drawn.drawsWhole(parts.last))
  }

  @Test("a still of a decoded picture is made, as a new generation stands one where it showed on a device")
  func stillOfDecodedPicture() async throws {
    let drawn = DrawnPicture()
    drawn.drew(try Self.picture(), PictureTag(generation: 3, frame: 1, qp: 22))
    let still = try #require(await drawn.still())
    #expect(still.generation == 3)
    #expect(still.image.width == 64)
    #expect(still.image.height == 40)
  }

  // A small picture as the decoder hands one over.
  private static func picture() throws -> CVPixelBuffer {
    var made: CVPixelBuffer?
    CVPixelBufferCreate(nil, 64, 40, kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, nil, &made)
    return try #require(made)
  }
}
