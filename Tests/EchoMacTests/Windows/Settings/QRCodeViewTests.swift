import CoreGraphics
import CoreImage
import EchoWire
import SwiftUI
import Testing
import Vision

@testable import EchoMac
@testable import EchoUI

@MainActor
struct QRCodeViewTests {
  @Test(
    "the tile the sheet shows, dots, rings and Echo's mark, reads back as its invite in light and dark",
    arguments: [false, true],
    [ColorScheme.light, .dark]
  )
  func readsBack(long: Bool, scheme: ColorScheme) async throws {
    let invite = try #require(long ? Invite.longestFixture : Invite.usualFixture)
    let code = try #require(await QRModules.make(invite.text))
    // A Retina screen, and one that is not.
    for scale in [2.0, 1.0] {
      let picture = try Self.draw(code, scheme: scheme, scale: scale)
      #expect(try Self.vision(picture) == invite.text, "Vision at \(scale)x")
      #expect(Self.coreImage(picture) == invite.text, "Core Image at \(scale)x")
    }
  }

  // The tile as the sheet shows it, on the window's ground around it.
  private static func draw(_ code: QRModules, scheme: ColorScheme, scale: CGFloat) throws -> CGImage {
    let renderer = ImageRenderer(
      content: QRCodeView(modules: code, label: "", side: PairCodeLayout.shown)
        .padding(Spacing.xl)
        .background(Colors.window)
        .environment(\.colorScheme, scheme)
    )
    renderer.scale = scale
    return try #require(renderer.cgImage)
  }

  private static func vision(_ picture: CGImage) throws -> String? {
    let request = VNDetectBarcodesRequest()
    request.symbologies = [.qr]
    try VNImageRequestHandler(cgImage: picture)
      .perform([request])
    return request.results?.first?.payloadStringValue
  }

  private static func coreImage(_ picture: CGImage) -> String? {
    let detector = CIDetector(
      ofType: CIDetectorTypeQRCode,
      context: nil,
      options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
    )
    let features = detector?.features(in: CIImage(cgImage: picture)) ?? []
    return features.compactMap { ($0 as? CIQRCodeFeature)?.messageString }.first
  }
}
