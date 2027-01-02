import CoreVideo
import Foundation
import Testing

@testable import EchoHost

struct FrameLineTests {
  private static let size = StreamSize(display: (64, 48), viewport: (64, 48))

  // A line whose stream runs at the size, with a converter that hands pictures on as they are.
  private static func running(_ line: inout FrameLine) {
    line.prepare(size, converter: { $0 })
    line.run { _, _, _ in }
  }

  private static func capture(at time: UInt64 = 0) throws -> Captured {
    var made: CVPixelBuffer?
    CVPixelBufferCreate(nil, size.width, size.height, kCVPixelFormatType_32BGRA, nil, &made)
    return Captured(
      picture: try #require(made),
      at: time,
      came: time,
      changed: ChangedArea(nil, width: size.width, height: size.height)
    )
  }

  private static func encodes(_ step: FrameLine.Step) -> Bool {
    if case .encode = step { true } else { false }
  }

  @Test("after a restart the bitrate encoder follows the link without retrying a still picture for a finer quantizer")
  func rateControlledStream() throws {
    var line = FrameLine(mode: .main420)
    Self.running(&line)
    line.forget()
    Self.running(&line)
    _ = line.arrived(try Self.capture(at: 1), at: 1)
    let (capture, request, step) = try #require(Self.encode(line.next(at: 1)))
    #expect(request.key && request.qp == QualityRule.reference)
    #expect(request.bytesPerSecond == LinkEstimate.starting)
    _ = line.encoded(Self.frame(of: request), as: request, of: capture, for: step)
    line.schedule.acknowledged(request.id, received: 2, at: 3)
    for time in [Sharpening.stillFor, Sharpening.longStill] {
      guard case .wait(until: nil) = line.next(at: time) else {
        Issue.record("a still frame scheduled more work")
        return
      }
    }
    line.schedule.requestKeyFrame()
    let (_, repeatRequest, _) = try #require(Self.encode(line.next(at: Sharpening.longStill)))
    #expect(repeatRequest.key && !repeatRequest.sharpening)
    #expect(repeatRequest.bytesPerSecond == line.schedule.linkRate)
  }

  @Test(
    "a capture that waited as the picture halted goes for no key frame asked of the stream after, which waits for a capture of its own"
  )
  func forgottenCaptureNeverGoes() throws {
    var kept = FrameLine()
    Self.running(&kept)
    _ = kept.arrived(try Self.capture(), at: 0)
    var halted = kept
    halted.forget()
    Self.running(&halted)
    kept.schedule.requestKeyFrame()
    halted.schedule.requestKeyFrame()
    let goes = kept.next(at: 0)
    let waits = halted.next(at: 0)
    #expect(Self.encodes(goes))
    #expect(!Self.encodes(waits))
  }

  @Test(
    "a picture whose encode came back after the picture was kept is the one the next session's key frame is made of"
  )
  func heldBackPictureGoesNext() throws {
    var line = FrameLine()
    Self.running(&line)
    _ = line.arrived(try Self.capture(at: 1), at: 1)
    let (first, firstAsked, firstStep) = try #require(Self.encode(line.next(at: 1)))
    _ = line.encoded(Self.frame(of: firstAsked), as: firstAsked, of: first, for: firstStep)
    _ = line.arrived(try Self.capture(at: 2), at: 2)
    let (second, secondAsked, secondStep) = try #require(Self.encode(line.next(at: 2)))
    line.kept()
    let outcome = line.encoded(Self.frame(of: secondAsked), as: secondAsked, of: second, for: secondStep)
    #expect(Self.heldBack(outcome))
    line.schedule.viewerShows()
    let (_, keyAsked, _) = try #require(Self.encode(line.next(at: 3)))
    #expect(keyAsked.key)
    #expect(keyAsked.capturedAt == 2)
  }

  @Test(
    "a key frame whose encode came back once the picture was kept, before the next session says what it shows, goes nowhere and costs the link nothing"
  )
  func keyHeldWhileKept() throws {
    var line = FrameLine()
    Self.running(&line)
    _ = line.arrived(try Self.capture(at: 1), at: 1)
    let (first, asked, step) = try #require(Self.encode(line.next(at: 1)))
    #expect(asked.key)
    line.kept()
    let outcome = line.encoded(Self.frame(of: asked), as: asked, of: first, for: step)
    #expect(Self.heldBack(outcome))
    #expect(line.schedule.inFlight(at: 1) == 0)
    line.schedule.viewerShows()
    let (_, keyAsked, _) = try #require(Self.encode(line.next(at: 2)))
    #expect(keyAsked.key)
    #expect(keyAsked.capturedAt == 1)
  }

  // What an encode step asks, if it is one.
  private static func encode(
    _ step: FrameLine.Step
  ) -> (Captured, EncodeRequest, FrameSchedule.Step)? {
    guard case .encode(let held, _, let request, let step) = step else {
      return nil
    }
    return (held, request, step)
  }

  // The frame an encoder makes as asked.
  private static func frame(of request: EncodeRequest) -> EncodedFrame {
    EncodedFrame(
      id: request.id,
      generation: request.generation,
      qp: request.qp,
      isKey: request.key,
      isSharpening: request.sharpening,
      parameterSets: [],
      units: Data([0, 0, 0, 1, 2]),
      capturedAt: request.capturedAt,
      encodedAt: request.capturedAt
    )
  }

  private static func heldBack(_ outcome: FrameLine.Outcome) -> Bool {
    if case .heldBack = outcome { true } else { false }
  }
}
