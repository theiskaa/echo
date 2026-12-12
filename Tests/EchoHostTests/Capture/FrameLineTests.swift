import CoreVideo
import Testing

@testable import EchoHost

struct FrameLineTests {
  private static let size = StreamSize(display: (64, 48), viewport: (64, 48))

  // A line whose stream runs at the size, with a converter that hands pictures on as they are.
  private static func running(_ line: inout FrameLine) {
    line.prepare(size, converter: { $0 })
    line.run { _, _, _ in }
  }

  private static func capture() throws -> Captured {
    var made: CVPixelBuffer?
    CVPixelBufferCreate(nil, size.width, size.height, kCVPixelFormatType_32BGRA, nil, &made)
    return Captured(
      picture: try #require(made),
      at: 0,
      changed: ChangedArea(nil, width: size.width, height: size.height)
    )
  }

  private static func encodes(_ step: FrameLine.Step) -> Bool {
    if case .encode = step { true } else { false }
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
}
